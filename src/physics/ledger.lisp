(in-package #:rhg.engine)

(defun debit-energy (patch units)
  (decf (patch-active patch) units)
  (incf (patch-spent patch) units))

(defun validate-entity-table (table kind handle-of)
  (let* ((rows (entity-table-rows table))
         (generations (entity-table-generations table))
         (free (make-array (length rows) :element-type 'bit :initial-element 0)))
    (loop for id across (entity-table-free table)
          do (assert (zerop (aref free id)))
             (setf (aref free id) 1))
    (loop for row across rows
          for id from 0
          do (if row
                 (let ((ref (funcall handle-of row)))
                   (assert (zerop (aref free id)))
                   (assert (eq (handle-kind ref) kind))
                   (assert (= (handle-id ref) id))
                   (assert (= (handle-generation ref) (aref generations id))))
                 (assert (= 1 (aref free id)))))))

(defun validate-world (world)
  "Audit the committed flat graph, incidence indexes, and both ledgers."
  (let* ((vertices (world-vertices world))
         (edges (world-edges world))
         (patches (world-patches world))
         (ports (world-ports world))
         (counts (make-array (length patches) :initial-element 0))
         (matter 0)
         (tokens 0))
    (validate-entity-table vertices :vertex #'vertex-handle)
    (validate-entity-table edges :edge #'hedge-handle)
    (loop for row across (entity-table-rows vertices)
          when row
            do (assert (patch-valid-p world (vertex-patch row)))
               (incf (aref counts (vertex-patch row)))
               (if (vertex-carrier row)
                   (multiple-value-bind (m n) (validate-carrier (vertex-carrier row))
                     (incf matter m)
                     (incf tokens n))
                   (incf matter)))
    (loop for row across (entity-table-rows edges)
          when row
            do (let ((endpoints (hedge-endpoints row)))
                 (assert (<= 2 (length endpoints) 3))
                 (assert (patch-valid-p world (hedge-payer row)))
                 (assert (< (upkeep-record-misses row) 4))
                 (loop for (endpoint . others) on endpoints
                       for vertex = (endpoint-vertex endpoint)
                       for a = (vertex-at world vertex)
                       do (assert a)
                          (assert (eq (hedge-handle row)
                                      (port-edge world vertex (endpoint-port endpoint))))
                          (dolist (other others)
                            (assert (not (eq vertex (endpoint-vertex other))))
                            (assert (patches-local-p
                                     world (vertex-patch a)
                                     (vertex-patch (vertex-at world (endpoint-vertex other))))))))
               (incf matter))
    (loop for edge across ports
          for index from 0
          when edge
            do (multiple-value-bind (id slot) (floor index +primitive-ports+)
                 (let ((vertex (row-at vertices id))
                       (row (row-at edges (handle-id edge))))
                   (assert (and vertex row (eq edge (hedge-handle row))))
                   (assert (find-if (lambda (endpoint)
                                      (and (eq (vertex-handle vertex) (endpoint-vertex endpoint))
                                           (= slot (endpoint-port endpoint))))
                                    (hedge-endpoints row))))))
    (loop for patch across patches
          for count across counts
          do (assert (= count (patch-children patch)))
             (assert (every (lambda (amount) (typep amount '(integer 0)))
                            (list (patch-matter patch) (patch-active patch) (patch-spent patch))))
             (incf matter (patch-matter patch))
             (incf tokens (+ (patch-active patch) (patch-spent patch))))
    (assert (= matter (ledger-matter (world-ledger world))))
    (assert (= tokens (ledger-tokens (world-ledger world))))
    t))
