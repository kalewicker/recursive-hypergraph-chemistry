(in-package #:rhg.engine)

(defun snapshot-table (table describe-row)
  (list (coerce (entity-table-free table) 'list)
        (coerce (entity-table-generations table) 'list)
        (map 'list (lambda (row) (when row (funcall describe-row row))) (entity-table-rows table))))

(defun snapshot-patch (patch)
  (list (patch-matter patch) (patch-active patch) (patch-spent patch)
        (patch-children patch) (patch-source-rate patch)))

(defun snapshot-carrier (carrier)
  (let* ((scope (carrier-scope carrier))
         (links (scope-edges scope)))
    (list (map 'list (lambda (row) (logior (ash (vertex-state row) 6) (vertex-role row)))
               (entity-table-rows (scope-vertices scope)))
          (map 'list (lambda (link) (when link (upkeep-record-misses link))) (entity-table-rows links))
          (coerce (entity-table-free links) 'list)
          (map 'list (lambda (binding) (when binding (upkeep-record-misses binding)))
               (carrier-bindings carrier))
          (upkeep-record-misses carrier)
          (snapshot-patch (carrier-pool carrier)))))

(defun snapshot-world (world)
  (list :rhg-fixed-2 (world-width world) (world-height world)
        (ledger-matter (world-ledger world)) (ledger-tokens (world-ledger world))
        (world-prng-state world) (world-attempt-clock world) (world-fast-epoch world)
        (world-outcomes world) (map 'list #'snapshot-patch (world-patches world))
        (snapshot-table
         (world-vertices world)
         (lambda (row)
           (let ((carrier (vertex-carrier row)))
             (list (vertex-patch row) (vertex-state row) (vertex-role row)
                   (when carrier (snapshot-carrier carrier))))))
        (snapshot-table
         (world-edges world)
         (lambda (row)
           (list (hedge-payer row)
                 (loop for end in (hedge-endpoints row)
                       collect (list (handle-id (endpoint-vertex end)) (endpoint-port end)))
                 (upkeep-record-misses row))))
        (world-upkeep-enabled-p world)
        (coerce (world-maintenance-counts world) 'list)))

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
    (check-type children (integer 0))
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

(defun restore-ribbon-carrier (form legacy)
  (flet ((build (bytes code-port pool)
           (assert (and (<= 1 (length bytes) +patch-cap+)
                        (every (lambda (byte) (typep byte '(unsigned-byte 7))) bytes)))
           (build-ribbon-carrier (apply #'token-vector bytes) code-port (restore-patch pool))))
    (if legacy
        (destructuring-bind (bytes code-port pool) form
          (check-type code-port boolean)
          (build bytes code-port pool))
        (destructuring-bind (bytes links free bindings shell-misses pool) form
          (assert (= 2 (length bindings)))
          (check-type shell-misses (integer 0 3))
          (let* ((carrier (build bytes (not (null (second bindings))) pool))
                 (scope (carrier-scope carrier))
                 (table (scope-edges scope)))
            (setf (upkeep-record-misses carrier) shell-misses)
            (assert (= (length links) (length (entity-table-rows table))))
            (assert (equal (sort (copy-list free) #'<)
                           (loop for misses in links for id from 0 unless misses collect id)))
            (dolist (id free)
              (detach-edge scope (row-at table id)))
            (loop for misses in links for id from 0
                  when misses
                    do (check-type misses (integer 0 3))
                       (setf (upkeep-record-misses (row-at table id)) misses))
            (loop for misses in bindings for slot from 0
                  do (if misses
                         (progn
                           (check-type misses (integer 0 3))
                           (setf (upkeep-record-misses (aref (carrier-bindings carrier) slot)) misses))
                         (setf (aref (carrier-bindings carrier) slot) nil)))
            carrier)))))

(defun restore-snapshot (form)
  (destructuring-bind (version width height matter tokens seed attempt epoch outcomes patches vertices edges
                        &optional (upkeep nil upkeep-supplied-p) (maintenance nil counts-supplied-p))
      form
    (let ((legacy (eq version :rhg-fixed-1)))
      (unless (or (and legacy (not upkeep-supplied-p))
                  (and (eq version :rhg-fixed-2) upkeep-supplied-p counts-supplied-p))
        (error "Unsupported checkpoint version or shape."))
      (check-type attempt rhg.util:u64)
      (check-type epoch rhg.util:u64)
      (assert (= epoch (floor attempt +fast-epoch-attempts+)))
      (let ((world (make-flat-world :width width :height height :seed seed :upkeep upkeep
                                    :reserves (list (list 0 matter tokens 0)))))
        (unless legacy
          (assert (= (length maintenance) (length *maintenance-keys*)))
          (loop for value in maintenance for id from 0
                do (check-type value (integer 0))
                   (setf (aref (world-maintenance-counts world) id) value)))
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
                          (when carrier (restore-ribbon-carrier carrier legacy))))))
        (restore-table
         (world-edges world) edges :edge
         (lambda (ref row)
           (destructuring-bind (payer pairs &optional (misses 0 supplied-p)) row
             (assert (eq supplied-p (not legacy)))
             (check-type misses (integer 0 3))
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
               (let ((edge (make-hedge ref payer ends)))
                 (setf (upkeep-record-misses edge) misses)
                 edge)))))
        (validate-world world)
        world))))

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
