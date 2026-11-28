(in-package #:rhg.engine)

(defun snapshot-table (table describe-row)
  (list (coerce (entity-table-free table) 'list)
        (coerce (entity-table-generations table) 'list)
        (map 'list (lambda (row) (when row (funcall describe-row row))) (entity-table-rows table))))

(defun snapshot-patch (patch)
  (list (patch-matter patch) (patch-active patch) (patch-spent patch)
        (patch-children patch) (patch-source-rate patch)))

(defun snapshot-world (world)
  (list :rhg-fixed-1 (world-width world) (world-height world)
        (ledger-matter (world-ledger world)) (ledger-tokens (world-ledger world))
        (world-prng-state world) (world-attempt-clock world) (world-fast-epoch world)
        (world-outcomes world) (map 'list #'snapshot-patch (world-patches world))
        (snapshot-table
         (world-vertices world)
         (lambda (row)
           (let ((carrier (vertex-carrier row)))
             (list (vertex-patch row) (vertex-state row) (vertex-role row)
                   (when carrier
                     (list (coerce (walk-ribbon carrier) 'list)
                           (not (null (aref (carrier-bindings carrier) 1)))
                           (snapshot-patch (carrier-pool carrier))))))))
        (snapshot-table
         (world-edges world)
         (lambda (row)
           (list (hedge-payer row)
                 (loop for end in (hedge-endpoints row)
                       collect (list (handle-id (endpoint-vertex end)) (endpoint-port end))))))))

(defun snapshot-checksum (form)
  (let* ((text (with-standard-io-syntax (write-to-string form :pretty nil :circle t)))
         (bytes (sb-ext:string-to-octets text :external-format :utf-8)))
    (rhg.util:fnv1a-64-bytes bytes)))

(defun checkpoint-world (world pathname)
  "Write a versioned, atomic checkpoint of a quiescent fixed-rule world."
  (when (and (world-scratch world) (tx-overlay-ticket (world-scratch world)))
    (error "Cannot checkpoint an open transaction."))
  (validate-world world)
  (let* ((path (merge-pathnames pathname))
         (form (snapshot-world world)))
    (uiop:with-temporary-file (:stream stream :pathname temporary
                               :directory (uiop:pathname-directory-pathname path))
      (with-standard-io-syntax
        (write (list (snapshot-checksum form) form) :stream stream :pretty nil)
        (terpri stream))
      :close-stream
      (uiop:rename-file-overwriting-target temporary path))
    path))

(defun restore-patch (form)
  (destructuring-bind (matter active spent children source-rate) form
    (dolist (value (list matter active spent source-rate))
      (check-type value (integer 0)))
    (check-type children (integer 0 64))
    (make-patch :matter matter :active active :spent spent :children children
                :source-rate source-rate)))

(defun restore-table (table form kind build-row)
  (destructuring-bind (free generations rows) form
    (let* ((stored (entity-table-rows table))
           (capacity (length stored)))
      (assert (= capacity (length generations) (length rows)))
      (assert (<= (length free) capacity))
      (setf (fill-pointer (entity-table-free table)) 0)
      (dolist (id free)
        (assert (typep id `(integer 0 ,(1- capacity))))
        (vector-push id (entity-table-free table)))
      (loop for id below capacity
            for row in rows
            for generation in generations
            do (check-type generation (integer 0))
               (setf (aref (entity-table-generations table) id) generation)
               (when row
                 (assert (plusp generation))
                 (setf (aref stored id) (funcall build-row (make-handle id generation kind) row)))))))

(defun restore-snapshot (form)
  (destructuring-bind (version width height matter tokens seed attempt epoch outcomes patches vertices edges) form
    (unless (eq version :rhg-fixed-1)
      (error "Unsupported checkpoint version."))
    (check-type attempt rhg.util:u64)
    (assert (= epoch (floor attempt +fast-epoch-attempts+)))
    (let ((world (make-flat-world :width width :height height :seed seed
                                 :reserves (list (list 0 matter tokens 0)))))
      (setf (world-attempt-clock world) attempt (world-fast-epoch world) epoch)
      (assert (= (length patches) (length (world-patches world))))
      (loop for patch in patches for id from 0
            do (setf (aref (world-patches world) id) (restore-patch patch)))
      (loop for (status . count) in outcomes
            do (check-type status keyword)
               (check-type count (integer 1))
               (assert (not (gethash status (world-outcome-counts world))))
               (setf (gethash status (world-outcome-counts world)) count))
      (assert (= attempt (reduce #'+ outcomes :key #'cdr)))
      (restore-table
       (world-vertices world) vertices :vertex
       (lambda (ref row)
         (destructuring-bind (patch state role carrier) row
           (assert (patch-valid-p world patch))
           (check-type state bit)
           (check-type role rhg.util:role-code)
           (make-vertex ref patch state role
                        (when carrier
                          (destructuring-bind (bytes code-port pool) carrier
                            (assert (and (<= 1 (length bytes) 64)
                                         (every (lambda (byte) (typep byte '(unsigned-byte 7))) bytes)))
                            (check-type code-port boolean)
                            (build-ribbon-carrier (apply #'token-vector bytes) code-port
                                                  (restore-patch pool))))))))
      (restore-table
       (world-edges world) edges :edge
       (lambda (ref row)
         (destructuring-bind (payer pairs) row
           (assert (patch-valid-p world payer))
           (assert (<= 2 (length pairs) 3))
           (let ((ends (loop for (id slot) in pairs
                             for vertex = (row-at (world-vertices world) id)
                             collect (progn
                                       (assert (and vertex (vertex-port-p vertex slot)))
                                       (let* ((vertex-ref (vertex-handle vertex))
                                              (index (port-index vertex-ref slot)))
                                         (assert (null (aref (world-ports world) index)))
                                         (setf (aref (world-ports world) index) ref)
                                         (make-endpoint vertex-ref slot))))))
             (make-hedge ref payer ends)))))
      (validate-world world)
      world)))

(defun restore-world (pathname)
  (with-open-file (stream pathname :external-format :utf-8)
    (with-standard-io-syntax
      (let ((*read-eval* nil)
            (eof (gensym)))
        (destructuring-bind (checksum form) (read stream)
          (unless (and (eq (read stream nil eof) eof)
                       (= checksum (snapshot-checksum form)))
            (error "Checkpoint checksum or framing mismatch."))
          (restore-snapshot form))))))
