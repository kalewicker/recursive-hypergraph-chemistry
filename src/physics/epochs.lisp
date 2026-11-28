(in-package #:rhg.engine)

(defconstant +fast-epoch-attempts+ 4096)

(defun diffuse-root-waste (world)
  (let* ((patches (world-patches world))
         (deltas (make-array (length patches) :initial-element 0)))
    (dotimes (a (length patches))
      (dolist (b (neighborhood world a))
        (when (< a b)
          (let* ((difference (- (patch-spent (aref patches a))
                                (patch-spent (aref patches b))))
                 (signed-amount (* (signum difference) (min 32 (floor (abs difference) 4)))))
            (decf (aref deltas a) signed-amount)
            (incf (aref deltas b) signed-amount)))))
    (loop for patch across patches for dw across deltas
          do (incf (patch-spent patch) dw))))

(defstruct (pore-request (:constructor make-pore-request (pool demand)))
  pool demand (grant 0) (remainder 0))

(defun rotate-requests (requests epoch)
  (let* ((size (length requests))
         (offset (mod epoch size)))
    (append (nthcdr offset requests) (subseq requests 0 offset))))

(defun settle-seepage (parent requests epoch)
  (let* ((available (patch-active parent))
         (total (reduce #'+ requests :key #'pore-request-demand)))
    (if (<= total available)
        (dolist (request requests)
          (setf (pore-request-grant request) (pore-request-demand request)))
        (let ((unassigned available))
          (dolist (request requests)
            (multiple-value-bind (grant remainder)
                (floor (* available (pore-request-demand request)) total)
              (setf (pore-request-grant request) grant
                    (pore-request-remainder request) remainder)
              (decf unassigned grant)))
          (loop repeat unassigned
                for request in (stable-sort (rotate-requests requests (1- epoch)) #'>
                                            :key #'pore-request-remainder)
                do (incf (pore-request-grant request)))))
    (dolist (request requests)
      (let ((grant (pore-request-grant request)))
        (decf (patch-active parent) grant)
        (incf (patch-active (pore-request-pool request)) grant)))))

(defun run-fast-resource-epoch (world)
  (let* ((patches (world-patches world))
         (requests (make-array (length patches) :initial-element nil)))
    (diffuse-root-waste world)
    (loop for patch across patches
          for recycled = (min (patch-source-rate patch) (patch-spent patch))
          do (decf (patch-spent patch) recycled)
             (incf (patch-active patch) recycled))
    ;; Fixed carriers are all direct children of root. Waste venting cannot
    ;; affect the active-energy opening balances used to compute pore demand.
    (loop for row across (entity-table-rows (world-vertices world))
          for carrier = (and row (vertex-carrier row))
          when carrier
            do (let* ((id (vertex-patch row))
                      (parent (aref patches id))
                      (inner (carrier-pool carrier))
                      (vent (ceiling (patch-spent inner) 2))
                      (demand (min 4 (floor (max 0 (- (patch-active parent) (patch-active inner))) 8))))
                 (decf (patch-spent inner) vent)
                 (incf (patch-spent parent) vent)
                 (when (plusp demand)
                   (loop for binding across (carrier-bindings carrier)
                         when (and binding (member (binding-direction binding) '(:in :both)))
                           do (push (make-pore-request inner demand) (aref requests id))))))
    (loop for patch across patches for pores across requests
          when pores do (settle-seepage patch (nreverse pores) (world-fast-epoch world)))))
