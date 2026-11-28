(in-package #:rhg.engine)

(defconstant +fast-epochs-per-upkeep+ 4)
(defconstant +upkeep-grace+ 4)

(defun world-upkeep-epoch (world)
  (floor (world-fast-epoch world) +fast-epochs-per-upkeep+))

(defun world-maintenance (world)
  (map 'list #'cons *maintenance-keys* (world-maintenance-counts world)))

(defun bump-maintenance (world key)
  (incf (aref (world-maintenance-counts world) (position key *maintenance-keys*))))

(defstruct (upkeep-due (:constructor due (kind object owner cost &optional port)))
  kind object owner cost port)

(defun upkeep-buckets (world)
  (let ((root (make-array (length (world-patches world)) :initial-element nil))
        (inner nil))
    (loop for edge across (entity-table-rows (world-edges world))
          when edge do (push (due :root-edge edge nil 1) (aref root (hedge-payer edge))))
    (loop for row across (entity-table-rows (world-vertices world))
          for carrier = (and row (vertex-carrier row))
          when carrier
            do (let ((items nil))
                 (loop for link across (entity-table-rows (scope-edges (carrier-scope carrier)))
                       when link do (push (due :link link row 1) items))
                 (loop for binding across (carrier-bindings carrier)
                       for port from 0
                       when binding do (push (due :binding binding row 1 port) items))
                 (push (due :shell carrier row 2) items)
                 (push (cons (carrier-pool carrier) (nreverse items)) inner)))
    (nconc (loop for items across root for patch across (world-patches world)
                 when items collect (cons patch (nreverse items)))
           (nreverse inner))))

(defun settle-upkeep (world pool items)
  (let* ((start (mod (1- (world-upkeep-epoch world)) (length items)))
         (overdue-p nil))
    (flet ((pay (item)
             (let ((record (upkeep-due-object item))
                   (cost (upkeep-due-cost item)))
               (if (>= (patch-active pool) cost)
                   (progn
                     (debit-energy pool cost)
                     (setf (upkeep-record-misses record) 0)
                     (bump-maintenance world :payments))
                   (progn
                     (bump-maintenance world :misses)
                     (when (= +upkeep-grace+ (incf (upkeep-record-misses record)))
                       (setf overdue-p t)))))))
      (mapc #'pay (nthcdr start items))
      (loop repeat start for item in items do (pay item)))
    ;; Cleanup order follows stable slot order, independent of payment rotation.
    (remove-if-not (lambda (item) (= +upkeep-grace+ (upkeep-record-misses (upkeep-due-object item))))
                   (if overdue-p items nil))))

(defun dissolve-edge (scope edge pool)
  (detach-edge scope edge)
  (incf (patch-matter pool)))

(defun dissolve-root-edge (world edge)
  (dissolve-edge (world-root world) edge (aref (world-patches world) (hedge-payer edge)))
  (bump-maintenance world :root-edges-lost))

(defun record-ribbon-damage (world row operation)
  (let ((carrier (vertex-carrier row)))
    (publish-ribbon-event world (make-ribbon-event world :maintenance operation row (1+ (carrier-version carrier))))
    (incf (carrier-version carrier))
    (setf (carrier-program carrier) :unread)))

(defun dissolve-binding (world row slot)
  (let* ((carrier (vertex-carrier row))
         (bindings (carrier-bindings carrier)))
    (when (aref bindings slot)
      (let ((edge (port-edge world (vertex-handle row) slot)))
        (when edge
          (dissolve-root-edge world (row-at (world-edges world) (handle-id edge)))))
      (record-ribbon-damage world row (if (zerop slot) :exec-binding-lost :code-binding-lost))
      (setf (aref bindings slot) nil (world-schedule world) nil)
      (incf (patch-matter (carrier-pool carrier)))
      (bump-maintenance world :bindings-lost))))

(defun dissolve-carrier (world row)
  (let* ((carrier (vertex-carrier row))
         (scope (carrier-scope carrier))
         (inner (carrier-pool carrier))
         (index (vertex-patch row))
         (parent (aref (world-patches world) index))
         (vertices (entity-table-rows (scope-vertices scope)))
         (remap (make-array (length vertices)))
         (released (table-live-count (scope-vertices scope))))
    (dotimes (slot (length (carrier-bindings carrier)))
      (dissolve-binding world row slot))
    (loop for atom across vertices for id from 0
          when atom
          do (setf (aref remap id)
                   (insert-row (world-vertices world) :vertex
                     (lambda (ref) (make-vertex ref index (vertex-state atom) (vertex-role atom))))))
    (loop for link across (entity-table-rows (scope-edges scope))
          when link
            do (let* ((ends (loop for end in (hedge-endpoints link)
                                  collect (make-endpoint (aref remap (handle-id (endpoint-vertex end)))
                                                         (endpoint-port end))))
                      (ref (insert-row (world-edges world) :edge
                             (lambda (handle)
                               (let ((edge (make-hedge handle index ends)))
                                 (setf (upkeep-record-misses edge) (upkeep-record-misses link))
                                 edge)))))
                 (dolist (end ends)
                   (setf (aref (world-ports world) (port-index (endpoint-vertex end) (endpoint-port end))) ref))))
    (publish-ribbon-event world (make-ribbon-event world :maintenance :shell-lost row nil))
    (erase-stored-row (world-vertices world) (vertex-handle row))
    (incf (patch-matter parent) (1+ (patch-matter inner)))
    (incf (patch-active parent) (patch-active inner))
    (incf (patch-spent parent) (patch-spent inner))
    (incf (patch-children parent) (1- released))
    (let ((peak (position :peak-patch-overflow *maintenance-keys*)))
      (setf (aref (world-maintenance-counts world) peak)
            (max (aref (world-maintenance-counts world) peak) (- (patch-children parent) +patch-cap+))))
    (setf (world-schedule world) nil)
    (bump-maintenance world :shells-lost)))

(defun run-upkeep-epoch (world)
  ;; Each live obligation is visited once. Cleanup is quiescent and a release
  ;; visits at most 64 direct children. Newly released edges wait until next epoch.
  (let ((overdue (loop for (pool . items) in (upkeep-buckets world)
                       append (settle-upkeep world pool items))))
    (dolist (kind '(:root-edge :link :binding :shell))
      (loop for item in overdue
            when (eq kind (upkeep-due-kind item))
              do (let ((object (upkeep-due-object item))
                       (owner (upkeep-due-owner item)))
                   (ecase kind
                     (:root-edge (dissolve-root-edge world object))
                     (:link (let ((carrier (vertex-carrier owner)))
                              (dissolve-edge (carrier-scope carrier) object (carrier-pool carrier))
                              (record-ribbon-damage world owner :link-lost)
                              (bump-maintenance world :ribbon-links-lost)))
                     (:binding (dissolve-binding world owner (upkeep-due-port item)))
                     (:shell (dissolve-carrier world owner))))))))
