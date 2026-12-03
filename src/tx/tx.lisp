(in-package #:rhg.engine)

(defstruct (transaction (:constructor make-transaction (world)))
  (world nil :type world :read-only t))

(defstruct tx-layer
  (rows (make-hash-table))
  (allocations (make-array (* 4 +edit-limit+) :fill-pointer 0 :initial-element nil)))

(defstruct tx-overlay
  ticket
  payer actor anchor ribbon-events lineage
  scope owner owner-row parent-scope parent-owner bindings path
  failure
  (edits 0)
  (match-left +match-limit+)
  (vm-left +vm-limit+)
  (call-depth 0)
  (calls 0)
  (boundary-signals 0)
  (boundary-active 0)
  (boundary-matter 0)
  (patch-paid-in 0)
  (patch-paid-out 0)
  (peak-frames 0)
  (active-carriers (make-array +call-depth-limit+ :initial-element nil))
  (vertices (make-tx-layer))
  (edges (make-tx-layer))
  (ports (make-hash-table))
  (pools (make-hash-table :test #'eq))
  (mailboxes (make-hash-table :test #'eq)))

(defun clear-overlay (overlay)
  (dolist (layer (list (tx-overlay-vertices overlay) (tx-overlay-edges overlay)))
    (clrhash (tx-layer-rows layer))
    (let ((allocations (tx-layer-allocations layer)))
      (fill allocations nil)
      (setf (fill-pointer allocations) 0)))
  (clrhash (tx-overlay-ports overlay))
  (clrhash (tx-overlay-pools overlay))
  (clrhash (tx-overlay-mailboxes overlay))
  (setf (tx-overlay-ticket overlay) nil
        (tx-overlay-failure overlay) nil
        (tx-overlay-actor overlay) nil
        (tx-overlay-scope overlay) nil
        (tx-overlay-path overlay) nil
        (tx-overlay-owner overlay) nil
        (tx-overlay-owner-row overlay) nil
        (tx-overlay-parent-scope overlay) nil
        (tx-overlay-parent-owner overlay) nil
        (tx-overlay-bindings overlay) nil
        (tx-overlay-anchor overlay) nil
        (tx-overlay-ribbon-events overlay) nil
        (tx-overlay-lineage overlay) nil
        (tx-overlay-edits overlay) 0
        (tx-overlay-match-left overlay) +match-limit+
        (tx-overlay-vm-left overlay) +vm-limit+
        (tx-overlay-call-depth overlay) 0
        (tx-overlay-calls overlay) 0
        (tx-overlay-boundary-signals overlay) 0
        (tx-overlay-boundary-active overlay) 0
        (tx-overlay-boundary-matter overlay) 0
        (tx-overlay-patch-paid-in overlay) 0
        (tx-overlay-patch-paid-out overlay) 0
        (tx-overlay-peak-frames overlay) 0))

(defun require-lineage-boundary (world)
  (when (and (world-scratch world) (tx-overlay-ticket (world-scratch world)))
    (error "Lineage capture requires a world with no open transaction.")))

(defun call-with-lineage (world function &key (window 256) emit rule-uses)
  "Call FUNCTION with no arguments and return a recorder for committed transactions.
EMIT, when supplied, receives a detached event after each completed transaction or step."
  (check-type window (integer 0))
  (when *lineage* (error "Cannot nest lineage capture sessions."))
  (require-lineage-boundary world)
  (let* ((*lineage* (make-lineage world (make-array window :initial-element nil)))
         (*lineage-emit* emit))
    (setf (lineage-rule-uses-p *lineage*) rule-uses)
    (unwind-protect
         (progn (funcall function)
                (require-lineage-boundary world)
                *lineage*)
      (setf (lineage-world *lineage*) nil)
      (clrhash (lineage-row-writers *lineage*))
      (clrhash (lineage-code-writers *lineage*)))))

(defun begin-tx (world payer &key actor anchor scope-path lineage-origin)
  "Reserve the world's overlay and pay the 1 U attempt fee at PAYER."
  (check-type lineage-origin (member nil :perturbation))
  (when (and lineage-origin actor)
    (error "A lineage perturbation label requires a host transaction."))
  (charge-work :transactions (+ 1 (length scope-path)))
  (let* ((owner-row (and scope-path (owner-at-path world scope-path)))
         (owner (and owner-row (vertex-carrier owner-row))))
    (when (and scope-path (null owner)) (return-from begin-tx (values nil :stale-handle)))
    (unless (if owner (eql payer 0) (patch-valid-p world payer))
      (return-from begin-tx (values nil :permission-denied)))
    (let* ((overlay (or (world-scratch world)
                        (setf (world-scratch world) (make-tx-overlay))))
           (scope (if owner (carrier-scope owner) (world-root world)))
           (patch (if owner (carrier-pool owner) (aref (world-patches world) payer)))
           (actor-row (and actor (scope-vertex scope actor))))
      (cond ((tx-overlay-ticket overlay) (values nil :conflict))
            ((or (and actor (null actor-row)) (and anchor (null (scope-vertex scope anchor))))
             (values nil :stale-handle))
            ((and actor-row (null (vertex-carrier actor-row))) (values nil :permission-denied))
            ((zerop (patch-active patch)) (values nil :no-energy))
            (t
             (let ((ticket (make-transaction world))
                   (actor-identity (carrier-identity actor-row))
                   (anchor-identity (ref-identity anchor)))
               (debit-energy patch 1)
               (setf (tx-overlay-ticket overlay) ticket
                     (tx-overlay-scope overlay) scope
                     (tx-overlay-path overlay) (mapcar #'ref-identity scope-path)
                     (tx-overlay-owner overlay) owner
                     (tx-overlay-owner-row overlay) owner-row
                     (tx-overlay-parent-scope overlay) (and owner (scope-at-path world (butlast scope-path)))
                     (tx-overlay-parent-owner overlay) (and owner (owner-at-path world (butlast scope-path)))
                     (tx-overlay-payer overlay) payer
                     (tx-overlay-lineage overlay)
                     (when (tracing-world-p world)
                       (make-lineage-transaction *lineage*
                                                 (or lineage-origin (if actor :endogenous :fixture))))
                     (tx-overlay-actor overlay) actor-identity
                     (tx-overlay-anchor overlay) anchor-identity)
               (values ticket :ready)))))))

(defun active-overlay (tx)
  (let ((overlay (world-scratch (transaction-world tx))))
    (when (eq tx (tx-overlay-ticket overlay))
      overlay)))

(defun abort-tx (tx)
  (let ((overlay (active-overlay tx)))
    (when overlay
      (clear-overlay overlay)
      :aborted)))

(defun fail-edit (overlay status)
  (setf (tx-overlay-failure overlay) status))

(defmacro with-tx-edit ((tx world overlay) &body body)
  (let ((edit (gensym "EDIT")))
    `(let* ((,world (transaction-world ,tx))
            (,overlay (active-overlay ,tx)))
       (charge-work :edits)
       (cond ((null ,overlay) :conflict)
             ((tx-overlay-failure ,overlay))
             ((>= (tx-overlay-edits ,overlay) +edit-limit+) (fail-edit ,overlay :vm-budget))
             (t
              (block ,edit
                (macrolet ((reject-edit (status)
                             (list 'return-from ',edit (list 'fail-edit ',overlay status))))
                  ,@body)))))))

(defun projected-row (layer table id)
  (multiple-value-bind (row written-p) (gethash id (tx-layer-rows layer))
    (if written-p row (row-at table id))))

(defun projected-vertex (overlay ref)
  (let ((table (scope-vertices (tx-overlay-scope overlay))))
    (when (and (handle-p ref) (eq (handle-kind ref) :vertex)
               (< (handle-id ref) (length (entity-table-rows table))))
      (let ((row (projected-row (tx-overlay-vertices overlay) table (handle-id ref))))
        (when (and row (eq ref (vertex-handle row)))
          (let ((trace (tx-overlay-lineage overlay)))
            (when trace (note-lineage-vertex trace row (tx-overlay-path overlay))))
          row)))))

(defun projected-port (overlay ref slot)
  (let ((index (port-index ref slot)))
    (multiple-value-bind (edge written-p) (gethash index (tx-overlay-ports overlay))
      (if written-p edge (aref (scope-ports (tx-overlay-scope overlay)) index)))))

(defun projected-bindings (overlay)
  (or (tx-overlay-bindings overlay)
      (when (tx-overlay-owner overlay)
        (carrier-bindings (tx-overlay-owner overlay)))))

(defun bound-interior-port-p (overlay ref port)
  (some (lambda (binding)
          (when binding
            (let ((end (binding-target binding)))
              (and (eq ref (endpoint-vertex end)) (= port (endpoint-port end))))))
        (projected-bindings overlay)))

(defun stage-port (overlay ref slot edge)
  (charge-work :edits)
  (setf (gethash (port-index ref slot) (tx-overlay-ports overlay)) edge))

(defun projected-pool (overlay pool)
  (or (gethash pool (tx-overlay-pools overlay))
      (setf (gethash pool (tx-overlay-pools overlay)) (copy-patch pool))))

(defun projected-patch (world overlay id)
  (projected-pool overlay (if (tx-overlay-owner overlay)
                              (carrier-pool (tx-overlay-owner overlay))
                              (aref (world-patches world) id))))

(defun mailbox-updates (overlay scope)
  (gethash (scope-mailboxes scope) (tx-overlay-mailboxes overlay)))

(defun projected-mailbox (overlay scope ref port)
  (let ((index (port-index ref port))
        (updates (mailbox-updates overlay scope)))
    (if updates
        (multiple-value-bind (value staged-p) (gethash index updates)
          (if staged-p value (aref (scope-mailboxes scope) index)))
        (aref (scope-mailboxes scope) index))))

(defun stage-mailbox (overlay scope ref port value)
  (charge-work :edits)
  (let* ((tables (tx-overlay-mailboxes overlay))
         (updates (or (mailbox-updates overlay scope)
                      (setf (gethash (scope-mailboxes scope) tables) (make-hash-table)))))
    (setf (gethash (port-index ref port) updates) value)))

(defun stage-mailbox-migration (overlay old-scope old new-scope new)
  (dotimes (port +port-slots+)
    (let ((value (projected-mailbox overlay old-scope old port)))
      (when value
        (stage-mailbox overlay new-scope new port value)))))

(defun copy-projected-mailboxes (overlay scope)
  (let ((copy (copy-seq (scope-mailboxes scope)))
        (updates (mailbox-updates overlay scope)))
    (when updates (maphash (lambda (index value) (setf (aref copy index) value)) updates))
    copy))

(defun publish-pool (pool staged)
  (setf (patch-matter pool) (patch-matter staged)
        (patch-active pool) (patch-active staged)
        (patch-spent pool) (patch-spent staged)
        (patch-children pool) (patch-children staged)))

(defun reserve-handle (layer table kind)
  (let* ((free (entity-table-free table))
         (allocations (tx-layer-allocations layer))
         (id (aref free (- (length free) (length allocations) 1)))
         (ref (make-handle id (1+ (aref (entity-table-generations table) id)) kind)))
    (vector-push ref allocations)
    ref))

(defun stage-row (overlay layer ref row &optional (edits 1))
  (charge-work :edits)
  (when (and (null row) (eq (handle-kind ref) :vertex))
    (let ((scope (tx-overlay-scope overlay)))
      (dotimes (port +port-slots+)
        (when (projected-mailbox overlay scope ref port)
          (stage-mailbox overlay scope ref port nil)))))
  (setf (gethash (handle-id ref) (tx-layer-rows layer)) row)
  (incf (tx-overlay-edits overlay) edits)
  (values :staged ref))

(defun tx-room-p (layer table count)
  (let ((allocations (tx-layer-allocations layer)))
    (<= (+ count (length allocations))
        (min (length (entity-table-free table)) (array-dimension allocations 0)))))

(defun tx-occupancy-allows-p (world overlay index projected delta)
  (if (tx-overlay-owner overlay)
      (let* ((table (scope-vertices (tx-overlay-scope overlay)))
             (opening (table-live-count table))
             (count opening))
        (maphash (lambda (id row)
                   (incf count (- (if row 1 0) (if (row-at table id) 1 0))))
                 (tx-layer-rows (tx-overlay-vertices overlay)))
        (<= (+ count delta) (max +patch-cap+ opening)))
      (let ((opening (patch-children (aref (world-patches world) index))))
        (<= (+ (patch-children projected) delta) (max +patch-cap+ opening)))))

(defun adjust-tx-occupancy (overlay patch delta)
  (unless (tx-overlay-owner overlay)
    (incf (patch-children patch) delta)))

(defun tx-new-atom (tx bit)
  (check-type bit bit)
  (with-tx-edit (tx world overlay)
    (let* ((payer (tx-overlay-payer overlay))
           (patch (projected-patch world overlay payer))
           (layer (tx-overlay-vertices overlay)))
      (unless (and (tx-occupancy-allows-p world overlay payer patch 1)
                   (tx-room-p layer (scope-vertices (tx-overlay-scope overlay)) 1))
        (reject-edit :scope-cap))
      (when (< (patch-active patch) 2) (reject-edit :no-energy))
      (when (zerop (patch-matter patch)) (reject-edit :no-matter))
      (let ((ref (reserve-handle layer (scope-vertices (tx-overlay-scope overlay)) :vertex)))
        (debit-energy patch 2)
        (decf (patch-matter patch))
        (adjust-tx-occupancy overlay patch 1)
        (stage-row overlay layer ref (make-vertex ref payer bit))))))

(defun tx-write-bit (tx ref bit)
  (with-tx-edit (tx world overlay)
    (let ((vertex (projected-vertex overlay ref))
          (payer (tx-overlay-payer overlay)))
      (unless vertex (reject-edit :stale-handle))
      (unless (and (not (vertex-carrier vertex))
                   (patches-local-p world payer (vertex-patch vertex)))
        (reject-edit :permission-denied))
      (let ((patch (projected-patch world overlay payer)))
        (when (zerop (patch-active patch)) (reject-edit :no-energy))
        (debit-energy patch 1)
        (stage-row overlay (tx-overlay-vertices overlay) ref
                   (make-vertex ref (vertex-patch vertex)
                                (if (null bit) (logxor 1 (vertex-state vertex)) bit)
                                (vertex-role vertex)))))))

(defun tx-flip (tx ref)
  (tx-write-bit tx ref nil))

(defun tx-set-bit (tx ref bit)
  (check-type bit bit)
  (tx-write-bit tx ref bit))

(defun tx-delete-atom (tx ref)
  (with-tx-edit (tx world overlay)
    (let ((vertex (projected-vertex overlay ref))
          (payer (tx-overlay-payer overlay)))
      (unless vertex (reject-edit :stale-handle))
      (unless (and (not (vertex-carrier vertex))
                   (patches-local-p world payer (vertex-patch vertex)))
        (reject-edit :permission-denied))
      (dotimes (port +primitive-ports+)
        (when (or (projected-port overlay ref port) (bound-interior-port-p overlay ref port))
          (reject-edit :blocked-port)))
      (let ((patch (projected-patch world overlay payer))
            (owner (projected-patch world overlay (vertex-patch vertex))))
        (when (zerop (patch-active patch)) (reject-edit :no-energy))
        (debit-energy patch 1)
        (incf (patch-matter owner))
        (adjust-tx-occupancy overlay owner -1)
        (stage-row overlay (tx-overlay-vertices overlay) ref nil)))))

(defun tx-add-edge (tx &rest pairs)
  "Stage a 2- or 3-endpoint hyperedge. Each pair is (vertex-handle port)."
  (with-tx-edit (tx world overlay)
    (unless (and (<= 2 (length pairs) 3)
                 (every (lambda (pair)
                          (and (consp pair) (consp (cdr pair)) (null (cddr pair))))
                        pairs))
      (reject-edit :permission-denied))
    (let* ((payer (tx-overlay-payer overlay))
           (vertices (loop for pair in pairs collect (projected-vertex overlay (first pair))))
           (cost (1+ (length pairs))))
      (when (member nil vertices) (reject-edit :stale-handle))
      (loop for (vertex . others) on vertices
            for index = (vertex-patch vertex)
            do (unless (and (patches-local-p world payer index)
                            (every (lambda (other)
                                     (patches-local-p world index (vertex-patch other)))
                                   others))
                 (reject-edit :permission-denied)))
      (loop for ((ref port) . others) on pairs
            for vertex in vertices
            do (unless (and (vertex-port-p vertex port)
                            (not (member ref others :key #'first))
                            (not (bound-interior-port-p overlay ref port))
                            (null (projected-port overlay ref port)))
                 (reject-edit :blocked-port)))
      (let ((patch (projected-patch world overlay payer))
            (layer (tx-overlay-edges overlay)))
        (unless (tx-room-p layer (scope-edges (tx-overlay-scope overlay)) 1)
          (reject-edit :scope-cap))
        (when (< (patch-active patch) cost) (reject-edit :no-energy))
        (when (zerop (patch-matter patch)) (reject-edit :no-matter))
        (let* ((ref (reserve-handle layer (scope-edges (tx-overlay-scope overlay)) :edge))
               (endpoints (loop for (vertex port) in pairs collect (make-endpoint vertex port))))
          (debit-energy patch cost)
          (decf (patch-matter patch))
          (dolist (endpoint endpoints)
            (stage-port overlay (endpoint-vertex endpoint) (endpoint-port endpoint) ref))
          (stage-row overlay layer ref (make-hedge ref payer endpoints)))))))

(defun tx-delete-edge (tx ref port)
  (with-tx-edit (tx world overlay)
    (let ((vertex (projected-vertex overlay ref))
          (payer (tx-overlay-payer overlay)))
      (unless vertex (reject-edit :stale-handle))
      (unless (patches-local-p world payer (vertex-patch vertex))
        (reject-edit :permission-denied))
      (unless (vertex-port-p vertex port) (reject-edit :blocked-port))
      (let ((edge (projected-port overlay ref port)))
        (unless edge (reject-edit :no-match))
        (let* ((layer (tx-overlay-edges overlay))
               (row (projected-row layer (scope-edges (tx-overlay-scope overlay)) (handle-id edge)))
               (patch (projected-patch world overlay payer))
               (owner (projected-patch world overlay (hedge-payer row))))
          (when (zerop (patch-active patch)) (reject-edit :no-energy))
          (debit-energy patch 1)
          (incf (patch-matter owner))
          (dolist (endpoint (hedge-endpoints row))
            (stage-port overlay (endpoint-vertex endpoint) (endpoint-port endpoint) nil))
          (stage-row overlay layer edge nil))))))

(defun sorted-keys (table)
  (sort (loop for key being the hash-keys in table collect key) #'<))

(defun publish-layer (layer table ids)
  (let ((allocations (tx-layer-allocations layer))
        (free (entity-table-free table))
        (rows (entity-table-rows table))
        (generations (entity-table-generations table)))
    (decf (fill-pointer free) (length allocations))
    (loop for ref across allocations
          do (setf (aref generations (handle-id ref)) (handle-generation ref)))
    (dolist (id ids)
      (let ((row (gethash id (tx-layer-rows layer))))
        (setf (aref rows id) row)
        (unless row
          (vector-push id free))))))

(defun lineage-vertex-value (row)
  (when row
    (list :ref (ref-identity (vertex-handle row)) :patch (vertex-patch row)
          :state (vertex-state row) :role (vertex-role row)
          :ribbon-version (when (vertex-carrier row) (carrier-version (vertex-carrier row))))))

(defun lineage-edge-value (row)
  (when row
    (list :ref (ref-identity (hedge-handle row)) :payer (hedge-payer row)
          :endpoints (loop for end in (hedge-endpoints row)
                           collect (list (ref-identity (endpoint-vertex end)) (endpoint-port end))))))

(defun lineage-effects (layer table ids describe-row)
  (loop for id in ids
        collect (list :slot id :before (funcall describe-row (row-at table id))
                      :after (funcall describe-row (gethash id (tx-layer-rows layer))))))

(defun lineage-pool-delta (overlay)
  ;; BEGIN-TX already paid the attempt fee in the live pool.
  (let ((matter 0) (active -1) (spent 1))
    (maphash (lambda (pool staged)
               (incf matter (- (patch-matter staged) (patch-matter pool)))
               (incf active (- (patch-active staged) (patch-active pool)))
               (incf spent (- (patch-spent staged) (patch-spent pool))))
             (tx-overlay-pools overlay))
    (list :matter matter :active active :spent spent)))

(defun describe-overlay-effects (overlay vertex-ids edge-ids)
  (let ((scope (tx-overlay-scope overlay)))
    (list :vertex-effects (lineage-effects (tx-overlay-vertices overlay) (scope-vertices scope)
                                           vertex-ids #'lineage-vertex-value)
          :edge-effects (lineage-effects (tx-overlay-edges overlay) (scope-edges scope)
                                         edge-ids #'lineage-edge-value)
          :staged-pool-delta (lineage-pool-delta overlay)
          :structural-ancestry (reverse (tx-overlay-ribbon-events overlay)))))

(defun prepare-lineage-event (world overlay trace vertex-ids edge-ids)
  (let* ((vertices (tx-overlay-vertices overlay))
         (actor (tx-overlay-actor overlay)))
    (setf (lineage-transaction-rows trace)
          (loop for id in vertex-ids
                for row = (gethash id (tx-layer-rows vertices))
                when row collect row))
    (copy-tree
     (append
      (list :type :lineage-event :schema +lineage-schema+ :id nil
            :attempt (world-attempt-clock world) :fast-epoch (world-fast-epoch world)
            :upkeep-epoch (world-upkeep-epoch world) :payer (tx-overlay-payer overlay)
            :scope-path (tx-overlay-path overlay) :actor actor :anchor (tx-overlay-anchor overlay)
            :origin (lineage-transaction-origin trace)
            :dependencies (reverse (lineage-transaction-reads trace))
            :dependencies-truncated (lineage-transaction-truncated-p trace))
      (describe-overlay-effects overlay vertex-ids edge-ids)
      (when (trace-rule-uses-p trace)
        (list :rule-uses (reverse (lineage-transaction-rule-uses trace))))))))

(defun commit-tx (tx)
  (let ((world (transaction-world tx))
        (overlay (active-overlay tx)))
    (unless overlay (return-from commit-tx :conflict))
    (when (tx-overlay-failure overlay)
      (return-from commit-tx (prog1 (tx-overlay-failure overlay) (abort-tx tx))))
    ;; Prepare the write order before publishing any part of the event.
    (let* ((trace (tx-overlay-lineage overlay))
           (trace (and trace (eq *lineage* (lineage-transaction-recorder trace)) trace))
           (vertices (tx-overlay-vertices overlay))
           (edges (tx-overlay-edges overlay))
           (ports (tx-overlay-ports overlay))
           (vertex-ids (sorted-keys (tx-layer-rows vertices)))
           (edge-ids (sorted-keys (tx-layer-rows edges)))
           (port-ids (sorted-keys ports))
           (event (when trace (prepare-lineage-event world overlay trace vertex-ids edge-ids))))
      (when (or (plusp (length (tx-layer-allocations vertices)))
                (some (lambda (id)
                        (let ((before (row-at (scope-vertices (tx-overlay-scope overlay)) id))
                              (after (gethash id (tx-layer-rows vertices))))
                          (or (null after)
                              (and before (/= (vertex-patch before) (vertex-patch after))))))
                      vertex-ids))
        (setf (world-schedule world) nil))
      (publish-layer vertices (scope-vertices (tx-overlay-scope overlay)) vertex-ids)
      (publish-layer edges (scope-edges (tx-overlay-scope overlay)) edge-ids)
      (dolist (id port-ids)
        (setf (aref (scope-ports (tx-overlay-scope overlay)) id) (gethash id ports)))
      (let ((owner (tx-overlay-owner overlay)))
        (when owner
          (when (tx-overlay-bindings overlay)
            (setf (carrier-bindings owner) (tx-overlay-bindings overlay)
                  (world-schedule world) nil))
          (when (or vertex-ids edge-ids port-ids (tx-overlay-bindings overlay))
            (setf (carrier-program owner) :unread)
            (incf (carrier-version owner))
            (when trace (push owner (lineage-transaction-carriers trace))))))
      ;; Pool and mailbox writes have independent keys. Publication order cannot affect their values.
      (maphash #'publish-pool (tx-overlay-pools overlay))
      (maphash (lambda (mailboxes updates)
                 (maphash (lambda (index value) (setf (aref mailboxes index) value)) updates))
               (tx-overlay-mailboxes overlay))
      (dolist (ribbon-event (nreverse (tx-overlay-ribbon-events overlay)))
        (publish-ribbon-event world ribbon-event))
      (incf (world-committed-calls world) (tx-overlay-calls overlay))
      (when *boundary-traffic*
        (incf (boundary-traffic-signals *boundary-traffic*) (tx-overlay-boundary-signals overlay))
        (incf (boundary-traffic-paid-active *boundary-traffic*) (tx-overlay-boundary-active overlay))
        (incf (boundary-traffic-paid-matter *boundary-traffic*) (tx-overlay-boundary-matter overlay)))
      (when *patch-activity*
        (incf (patch-activity-paid-in *patch-activity*) (tx-overlay-patch-paid-in overlay))
        (incf (patch-activity-paid-out *patch-activity*) (tx-overlay-patch-paid-out overlay)))
      (clear-overlay overlay)
      (when trace (publish-lineage trace event))
      :commit-ok)))

(defun transact (world payer edit-function &key scope-path lineage-origin)
  "Pay for one attempt, apply EDIT-FUNCTION, and commit. LINEAGE-ORIGIN may label a perturbation."
  (multiple-value-bind (tx status) (begin-tx world payer :scope-path scope-path :lineage-origin lineage-origin)
    (if tx
        (unwind-protect
             (progn (funcall edit-function tx)
                    (commit-tx tx))
          (abort-tx tx))
        status)))
