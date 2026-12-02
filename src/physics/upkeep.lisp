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

(defun upkeep-buckets (world locations)
  (let ((root (make-array (length (world-patches world)) :initial-element nil))
        (inner nil))
    (charge-work :maintenance (+ (length root) (length (entity-table-rows (world-edges world)))))
    (loop for edge across (entity-table-rows (world-edges world))
          when edge do (push (due :root-edge edge nil 1) (aref root (hedge-payer edge))))
    (loop for location in locations
          for row = (first location)
          for carrier = (vertex-carrier row)
          do (let ((items nil))
                 (charge-work :maintenance (+ 1 (length (entity-table-rows (scope-edges (carrier-scope carrier))))
                                               (length (carrier-bindings carrier))))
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
             (charge-work :maintenance)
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
  (charge-work :maintenance (+ 1 (length (hedge-endpoints edge))))
  (detach-edge scope edge)
  (incf (patch-matter pool)))

(defun dissolve-root-edge (world edge)
  (dissolve-edge (world-root world) edge (aref (world-patches world) (hedge-payer edge)))
  (bump-maintenance world :root-edges-lost))

(defun location-scope-path (location by-row)
  (loop for owner = (third location) then (third (gethash owner by-row))
        while owner
        collect (ref-identity (vertex-handle owner)) into path
        finally (return (nreverse path))))

(defun record-ribbon-damage (world row operation &optional path)
  (let ((carrier (vertex-carrier row)))
    (publish-ribbon-event world (make-ribbon-event world :maintenance operation row (1+ (carrier-version carrier))
                                                  :scope-path path))
    (incf (carrier-version carrier))
    (setf (carrier-program carrier) :unread)))

(defun dissolve-exterior-edge (world edge parent-scope parent-owner by-row)
  (if parent-owner
      (progn
        (dissolve-edge parent-scope edge (carrier-pool (vertex-carrier parent-owner)))
        (record-ribbon-damage world parent-owner :link-lost (location-scope-path (gethash parent-owner by-row) by-row))
        (bump-maintenance world :ribbon-links-lost))
      (dissolve-root-edge world edge)))

(defun dissolve-binding-at (world location slot by-row)
  ;; If a higher binding reserves this exterior port, loss propagates
  ;; outward through that reservation until it reaches a free port or edge.
  (loop while location
        do (charge-work :maintenance)
           (destructuring-bind (row parent-scope parent-owner depth) location
             (declare (ignore depth))
             (let* ((carrier (vertex-carrier row))
                    (bindings (carrier-bindings carrier))
                    (ref (vertex-handle row)))
               (unless (aref bindings slot) (return))
               (let ((edge (scope-incidence parent-scope ref slot)))
                 (when edge
                   (dissolve-exterior-edge world (row-at (scope-edges parent-scope) (handle-id edge))
                                           parent-scope parent-owner by-row)))
               (record-ribbon-damage world row (if (zerop slot) :exec-binding-lost :code-binding-lost)
                                     (location-scope-path location by-row))
               (setf (aref bindings slot) nil
                     (aref (scope-mailboxes parent-scope) (port-index ref slot)) nil
                     (world-schedule world) nil)
               (incf (patch-matter (carrier-pool carrier)))
               (bump-maintenance world :bindings-lost)
               (let ((outer-port (and parent-owner
                                      (position-if (lambda (binding)
                                                     (and binding (matching-endpoint-p (binding-target binding)
                                                                                        ref slot)))
                                                   (carrier-bindings (vertex-carrier parent-owner))))))
                 (setf location (and outer-port (gethash parent-owner by-row))
                       slot outer-port))))))

(defun dissolve-binding (world row slot)
  "Remove a root shell's binding for a controlled fixture."
  (dissolve-binding-at world (list row (world-root world) nil 1) slot nil))

(defun grow-table-for-release (table required)
  (let* ((free (entity-table-free table))
         (missing (- required (length free))))
    (when (plusp missing)
      (let* ((extra (+ missing +edit-limit+))
             (old-capacity (length (entity-table-rows table)))
             (capacity (+ old-capacity extra))
             (new-free (make-array capacity :element-type 'fixnum :fill-pointer (+ extra (length free)))))
        (dotimes (id extra)
          (setf (aref new-free id) (- capacity 1 id)))
        (replace new-free free :start1 extra)
        (setf (entity-table-free table) new-free
              (entity-table-rows table) (adjust-array (entity-table-rows table) capacity :initial-element nil)
              (entity-table-generations table) (adjust-array (entity-table-generations table) capacity
                                                             :initial-element 0))))))

(defun dissolve-carrier-at (world location by-row)
  (destructuring-bind (row parent-scope parent-owner depth) location
    (declare (ignore depth))
    (let* ((carrier (vertex-carrier row))
           (scope (carrier-scope carrier))
           (inner (carrier-pool carrier))
           (index (vertex-patch row))
           (parent (location-parent-pool world row parent-owner))
           (vertices (scope-vertices scope))
           (outer-vertices (scope-vertices parent-scope))
           (links (scope-edges scope))
           (remap (make-array (length (entity-table-rows vertices))))
           (released (table-live-count vertices)))
      (charge-work :maintenance (+ (length (entity-table-rows vertices)) (length (entity-table-rows links))))
      (dotimes (slot (length (carrier-bindings carrier)))
        (dissolve-binding-at world location slot by-row))
      (grow-table-for-release outer-vertices released)
      (grow-table-for-release (scope-edges parent-scope) (table-live-count links))
      (let ((size (* +port-slots+ (length (entity-table-rows outer-vertices)))))
        (unless (= size (length (scope-ports parent-scope)))
          (setf (scope-ports parent-scope) (adjust-array (scope-ports parent-scope) size :initial-element nil)
                (scope-mailboxes parent-scope) (adjust-array (scope-mailboxes parent-scope) size :initial-element nil))))
      (loop for child across (entity-table-rows vertices) for id from 0
            when child
              do (setf (aref remap id)
                       (insert-row outer-vertices :vertex
                         (lambda (ref) (migrated-vertex child ref index))))
                 (replace (scope-mailboxes parent-scope) (scope-mailboxes scope)
                          :start1 (* +port-slots+ (handle-id (aref remap id)))
                          :start2 (* +port-slots+ id) :end2 (* +port-slots+ (1+ id))))
      (flet ((remap-ref (ref) (aref remap (handle-id ref))))
        (loop for link across (entity-table-rows links)
              when link do (attach-stored-edge parent-scope link index
                                               (mapcar (lambda (end) (remap-endpoint end #'remap-ref))
                                                       (hedge-endpoints link)))))
      (publish-ribbon-event world (make-ribbon-event world :maintenance :shell-lost row nil
                                                    :scope-path (location-scope-path location by-row)))
      (erase-stored-row outer-vertices (vertex-handle row))
      (incf (patch-matter parent) (1+ (patch-matter inner)))
      (incf (patch-active parent) (patch-active inner))
      (incf (patch-spent parent) (patch-spent inner))
      (if parent-owner
          (record-ribbon-damage world parent-owner :child-shell-lost
                                (location-scope-path (gethash parent-owner by-row) by-row))
          (let ((peak (position :peak-patch-overflow *maintenance-keys*)))
            (incf (patch-children parent) (1- released))
            (setf (aref (world-maintenance-counts world) peak)
                  (max (aref (world-maintenance-counts world) peak)
                       (- (patch-children parent) +patch-cap+)))))
      (setf (world-schedule world) nil)
      (bump-maintenance world :shells-lost))))

(defun run-upkeep-epoch (world)
  (let* ((locations (child-scopes world))
         (by-row (make-hash-table :test #'eq))
         (overdue (loop for (pool . items) in (upkeep-buckets world locations)
                        append (settle-upkeep world pool items)))
         (shells nil))
    (dolist (location locations)
      (setf (gethash (first location) by-row) location))
    (dolist (item overdue)
      (let ((object (upkeep-due-object item)) (owner (upkeep-due-owner item)))
        (ecase (upkeep-due-kind item)
          (:root-edge (dissolve-root-edge world object))
          (:link
           (let ((carrier (vertex-carrier owner)))
             (dissolve-edge (carrier-scope carrier) object (carrier-pool carrier))
             (record-ribbon-damage world owner :link-lost
                                   (location-scope-path (gethash owner by-row) by-row))
             (bump-maintenance world :ribbon-links-lost)))
          (:binding)
          (:shell (push (gethash owner by-row) shells)))))
    (dolist (item overdue)
      (when (eq :binding (upkeep-due-kind item))
        (dissolve-binding-at world (gethash (upkeep-due-owner item) by-row)
                             (upkeep-due-port item) by-row)))
    (dolist (location (stable-sort (nreverse shells) #'> :key #'fourth))
      (dissolve-carrier-at world location by-row))))
