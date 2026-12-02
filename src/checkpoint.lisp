(in-package #:rhg.engine)

(defun snapshot-table (table describe-row)
  (charge-work :state (+ (length (entity-table-free table))
                         (length (entity-table-generations table)) (length (entity-table-rows table))))
  (list (coerce (entity-table-free table) 'list)
        (coerce (entity-table-generations table) 'list)
        (map 'list (lambda (row) (when row (funcall describe-row row))) (entity-table-rows table))))

(defun snapshot-patch (patch)
  (charge-work :state)
  (list (patch-matter patch) (patch-active patch) (patch-spent patch)
        (patch-children patch) (patch-source-rate patch)))

(defun snapshot-edge (row)
  (list (hedge-payer row)
        (loop for end in (hedge-endpoints row)
              collect (list (handle-id (endpoint-vertex end)) (endpoint-port end)))
        (upkeep-record-misses row)))

(defun snapshot-vertex (row)
  (let ((carrier (vertex-carrier row)))
    (list (vertex-patch row) (vertex-state row) (vertex-role row)
          (when carrier (snapshot-carrier carrier)))))

(defun snapshot-mailboxes (scope)
  (charge-work :state (length (scope-mailboxes scope)))
  (loop for value across (scope-mailboxes scope) for index from 0
        when value collect (cons index value)))

(defun snapshot-carrier (carrier)
  (charge-work :state (length (carrier-bindings carrier)))
  (let ((scope (carrier-scope carrier)))
    (list (snapshot-table (scope-vertices scope) #'snapshot-vertex)
          (snapshot-table (scope-edges scope) #'snapshot-edge)
          (map 'list (lambda (binding)
                       (when binding
                         (let ((target (binding-target binding)))
                           (list (handle-id (endpoint-vertex target)) (endpoint-port target)
                                 (binding-direction binding) (upkeep-record-misses binding)))))
               (carrier-bindings carrier))
          (upkeep-record-misses carrier)
          (carrier-version carrier)
          (snapshot-patch (carrier-pool carrier))
          (snapshot-mailboxes scope))))

(defun snapshot-world (world)
  (list :rhg-ribbon-7 (world-width world) (world-height world)
        (ledger-matter (world-ledger world)) (ledger-tokens (world-ledger world))
        (world-prng-state world) (world-attempt-clock world) (world-fast-epoch world)
        (world-outcomes world) (map 'list #'snapshot-patch (world-patches world))
        (snapshot-table (world-vertices world) #'snapshot-vertex)
        (snapshot-table (world-edges world) #'snapshot-edge)
        (world-upkeep-enabled-p world)
        (coerce (world-maintenance-counts world) 'list)
        (list (world-decoder-mode world) (world-editable-ribbons-p world)
              (world-ribbon-event-count world) (world-ribbon-events world)
              (coerce (world-ribbon-origin-counts world) 'list) (world-hierarchy-p world)
              (world-interfaces-p world) (snapshot-mailboxes (world-root world))
              (world-interior-contacts world) (world-scoped-attempts world)
              (world-calls-p world) (world-cache-p world) (world-call-metrics world))))

(defun snapshot-checksum (form)
  (let* ((text (with-standard-io-syntax (write-to-string form :pretty nil :circle t)))
         (bytes (sb-ext:string-to-octets text :external-format :utf-8)))
    (rhg.util:fnv1a-64-bytes bytes)))

(defun write-checkpoint-form (form path &optional before-publish)
  (uiop:with-temporary-file (:stream stream :pathname temporary
                             :directory (uiop:pathname-directory-pathname path))
    (with-standard-io-syntax
      (write (list (snapshot-checksum form) form) :stream stream :pretty nil)
      (terpri stream))
    :close-stream
    (when before-publish (funcall before-publish))
    (uiop:rename-file-overwriting-target temporary path)))

(defun previous-checkpoint-path (path)
  (merge-pathnames (concatenate 'string (file-namestring path) ".previous")
                   (uiop:pathname-directory-pathname path)))

(defun restore-patch (form)
  (charge-work :state)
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
      (charge-work :state (+ capacity (length free)))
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

(defun restore-legacy-carrier (form version)
  (flet ((build (bytes code-port pool)
           (assert (and (<= 1 (length bytes) +patch-cap+)
                        (every (lambda (byte) (typep byte '(unsigned-byte 7))) bytes)))
           (build-ribbon-carrier (apply #'token-vector bytes) code-port (restore-patch pool))))
    (if (eq version :rhg-fixed-1)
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
            (assert (= (length links) (1- (length bytes))))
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

(defun restore-edge-table (scope form payer-valid-p &optional legacy)
  (restore-table
   (scope-edges scope) form :edge
   (lambda (ref row)
     (destructuring-bind (payer pairs &optional (misses 0 supplied-p)) row
       (assert (eq supplied-p (not legacy)))
       (check-type misses (integer 0 3))
       (assert (funcall payer-valid-p payer))
       (assert (<= 2 (length pairs) 3))
       (let* ((ends (loop for (id slot) in pairs
                          for vertex = (row-at (scope-vertices scope) id)
                          collect (progn
                                    (assert (and vertex (vertex-port-p vertex slot)))
                                    (let ((vertex-ref (vertex-handle vertex)))
                                      (assert (null (ribbon-port scope vertex-ref slot)))
                                      (setf (ribbon-port scope vertex-ref slot) ref)
                                      (make-endpoint vertex-ref slot)))))
              (edge (make-hedge ref payer ends)))
         (setf (upkeep-record-misses edge) misses)
         edge)))))

(defun restore-scoped-vertex (ref row version patch-valid-p)
  (destructuring-bind (patch state role carrier) row
    (assert (funcall patch-valid-p patch))
    (check-type state bit)
    (check-type role rhg.util:role-code)
    (make-vertex ref patch state role (when carrier (restore-ribbon-carrier carrier version)))))

(defun restore-mailboxes (scope entries)
  (charge-work :state (length entries))
  (let ((mailboxes (scope-mailboxes scope)))
    (loop for (index . value) in entries
          do (check-type index (integer 0))
             (check-type value (integer 0 3))
             (assert (null (aref mailboxes index)))
             (setf (aref mailboxes index) value))))

(defun restore-ribbon-carrier (form version)
  (unless (member version '(:rhg-ribbon-3 :rhg-ribbon-4 :rhg-ribbon-5 :rhg-ribbon-6 :rhg-ribbon-7))
    (return-from restore-ribbon-carrier (restore-legacy-carrier form version)))
  (destructuring-bind (tokens links bindings misses revision pool &optional mailboxes) form
    (charge-work :state (length bindings))
    (assert (= (length bindings) (if (member version '(:rhg-ribbon-6 :rhg-ribbon-7)) +port-slots+ 2)))
    (check-type misses (integer 0 3))
    (check-type revision (integer 0))
    (assert (= (length form) (if (member version '(:rhg-ribbon-6 :rhg-ribbon-7)) 7 6)))
    (let* ((vertex-capacity (length (third tokens)))
           (edge-capacity (length (third links)))
           (scope (make-root-scope (make-entity-table vertex-capacity)
                                   (make-entity-table edge-capacity)
                                   (make-array (* +port-slots+ vertex-capacity) :initial-element nil)))
           (vertices (scope-vertices scope))
           (carrier (make-carrier scope (empty-bindings) (restore-patch pool))))
      (restore-table vertices tokens :vertex
                     (lambda (ref token)
                       (if (member version '(:rhg-ribbon-5 :rhg-ribbon-6 :rhg-ribbon-7))
                           (restore-scoped-vertex ref token version (lambda (patch) (eql patch 0)))
                           (progn (check-type token (unsigned-byte 7)) (token-vertex ref token)))))
      (restore-edge-table scope links (lambda (payer) (eql payer 0)))
      (loop for description in bindings for slot from 0
            when description
              do (destructuring-bind (target port direction streak) description
                   (check-type port (integer 0 7))
                   (assert (member direction '(:in :out :both)))
                   (check-type streak (integer 0 3))
                   (let* ((row (row-at vertices target))
                          (binding (make-binding (make-endpoint (vertex-handle row) port) direction)))
                     (setf (upkeep-record-misses binding) streak
                           (aref (carrier-bindings carrier) slot) binding))))
      (setf (upkeep-record-misses carrier) misses
            (carrier-version carrier) revision)
      (restore-mailboxes scope mailboxes)
      carrier)))

(defun checkpoint-identity-p (identity versioned)
  (and (= (length identity) (if versioned 3 2))
       (typep (first identity) '(integer 0))
       (typep (second identity) '(integer 1))
       (or (not versioned) (typep (third identity) '(integer 0)))))

(defun validate-checkpoint-event (event attempt)
  ;; A checkpoint promoted from v4 may still carry events without scope paths.
  (assert (equal (loop for key in event by #'cddr collect key)
                 (if (= (length event) 18)
                     '(:attempt :origin :operation :target :new-version :actor :anchor :source :details)
                     '(:attempt :origin :operation :target :new-version :actor :anchor :source :details :scope-path))))
  (destructuring-bind (&key ((:attempt event-attempt)) origin operation target new-version actor
                            anchor source details scope-path)
      event
    (declare (ignore details))
    (assert (typep event-attempt `(integer 0 ,attempt)))
    (assert (find origin *ribbon-event-origins*))
    (check-type operation keyword)
    (assert (checkpoint-identity-p target t))
    (assert (or (null new-version) (typep new-version '(integer 0))))
    (assert (or (null actor) (checkpoint-identity-p actor t)))
    (assert (or (null anchor) (checkpoint-identity-p anchor nil)))
    (assert (or (null source) (checkpoint-identity-p source t)))
    (assert (every (lambda (identity) (checkpoint-identity-p identity nil)) scope-path))))

(defun restore-snapshot (form)
  (destructuring-bind (version width height matter tokens seed attempt epoch outcomes patches vertices edges
                        &optional (upkeep nil upkeep-supplied-p) (maintenance nil counts-supplied-p)
                          (ribbon-state nil ribbon-state-supplied-p))
      form
    (let ((legacy (eq version :rhg-fixed-1))
          (has-ribbon-state (not (null (member version '(:rhg-ribbon-4 :rhg-ribbon-5 :rhg-ribbon-6 :rhg-ribbon-7))))))
      (unless (and (eq has-ribbon-state ribbon-state-supplied-p)
                   (or (and legacy (not upkeep-supplied-p))
                       (and (member version '(:rhg-fixed-2 :rhg-ribbon-3 :rhg-ribbon-4 :rhg-ribbon-5 :rhg-ribbon-6 :rhg-ribbon-7))
                            upkeep-supplied-p counts-supplied-p)))
        (error "Unsupported checkpoint version or shape."))
      (check-type attempt rhg.util:u64)
      (check-type epoch rhg.util:u64)
      (check-type width (integer 1 256))
      (check-type height (integer 1 256))
      (check-type matter (integer 0))
      (check-type tokens (integer 0))
      ;; Compare declared capacities to the actual data before allocating the world.
      (assert (= (length patches) (* width height)))
      (assert (= (+ matter +edit-limit+) (length (third vertices)) (length (third edges))))
      (assert (= epoch (floor attempt +fast-epoch-attempts+)))
      (when has-ribbon-state
        (assert (= (length ribbon-state)
                   (ecase version (:rhg-ribbon-4 5) (:rhg-ribbon-5 6)
                                  (:rhg-ribbon-6 10) (:rhg-ribbon-7 13)))))
      (destructuring-bind (mode editable event-count events origin-counts &optional hierarchy interfaces mailboxes (contacts 0) (scoped-attempts 0)
                             calls (cache t) call-metrics)
          (if has-ribbon-state ribbon-state '(:strict t 0 nil (0 0 0)))
        (check-type event-count (integer 0))
        (check-type scoped-attempts rhg.util:u64)
        (assert (<= scoped-attempts attempt))
        (assert (= (length events) (min event-count +ribbon-event-window+)))
        (assert (= (length origin-counts) (length *ribbon-event-origins*)))
        (assert (every (lambda (count) (typep count '(integer 0))) origin-counts))
        (assert (= event-count (reduce #'+ origin-counts)))
        (let ((world (make-flat-world :width width :height height :seed seed :upkeep upkeep
                                      :decoder-mode mode :editable-ribbons editable :hierarchy hierarchy :interfaces interfaces :interior-contacts contacts
                                      :calls calls :cache cache
                                      :reserves (list (list 0 matter tokens 0)))))
          (when (eq version :rhg-ribbon-7)
            (assert (and (= (length call-metrics) 8)
                         (equal (loop for key in call-metrics by #'cddr collect key)
                                '(:committed-calls :peak-frames :match-checks :vm-instructions))))
            (destructuring-bind (&key committed-calls peak-frames match-checks vm-instructions) call-metrics
              (check-type committed-calls (integer 0))
              (check-type peak-frames (integer 0 8))
              (check-type match-checks (integer 0))
              (check-type vm-instructions (integer 0))
              (setf (world-committed-calls world) committed-calls
                    (world-peak-call-depth world) peak-frames
                    (world-match-checks world) match-checks
                    (world-vm-instructions world) vm-instructions)))
          (setf (world-ribbon-event-count world) (- event-count (length events)))
          (dolist (event events)
            (validate-checkpoint-event event attempt)
            (publish-ribbon-event world event))
          (assert (every #'<= (world-ribbon-origin-counts world) origin-counts))
          (replace (world-ribbon-origin-counts world) origin-counts)
          (unless legacy
            (assert (= (length maintenance) (length *maintenance-keys*)))
            (loop for value in maintenance for id from 0
                  do (check-type value (integer 0))
                     (setf (aref (world-maintenance-counts world) id) value)))
          (setf (world-attempt-clock world) attempt (world-fast-epoch world) epoch
                (world-scoped-attempts world) scoped-attempts)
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
             (restore-scoped-vertex ref row version (lambda (patch) (patch-valid-p world patch)))))
          (restore-edge-table (world-root world) edges (lambda (payer) (patch-valid-p world payer)) legacy)
          (restore-mailboxes (world-root world) mailboxes)
          (validate-world world)
          world)))))

(define-condition invalid-checkpoint (error)
  ((path :initarg :path :reader invalid-checkpoint-path)
   (cause :initarg :cause :reader invalid-checkpoint-cause))
  (:report (lambda (condition stream)
             (format stream "Invalid checkpoint ~A: ~A" (invalid-checkpoint-path condition)
                     (invalid-checkpoint-cause condition)))))

(defun reject-checkpoint-macro (stream character)
  (declare (ignore stream))
  (error "Reader macro ~S is outside the checkpoint format." character))

(defun checkpoint-literals-p (form)
  (loop with pending = (list form)
        while pending
        for node = (pop pending)
        do (cond ((consp node) (push (cdr node) pending) (push (car node) pending))
                 ((or (typep node 'boolean) (keywordp node) (integerp node)))
                 (t (return nil)))
        finally (return t)))

(defun read-checkpoint (pathname)
  (with-open-file (stream pathname :external-format :utf-8)
    (charge-work :checkpoint-bytes (file-length stream))
    (handler-case
        (with-standard-io-syntax
          (let ((*read-eval* nil)
                (*readtable* (copy-readtable nil))
                (eof (gensym)))
            ;; Checkpoints contain lists, keywords, booleans, and integers.
            ;; In particular, dispatch syntax can construct cycles or arrays.
            (dolist (character '(#\# #\" #\' #\` #\,))
              (set-macro-character character #'reject-checkpoint-macro))
            (destructuring-bind (checksum form) (read stream)
              (unless (and (typep checksum 'rhg.util:u64)
                           (eq (read stream nil eof) eof)
                           (checkpoint-literals-p form)
                           (= checksum (snapshot-checksum form)))
                (error "Checkpoint checksum or framing mismatch."))
              (values (restore-snapshot form) form))))
      (work-exhausted (condition) (error condition))
      (file-error (condition) (error condition))
      (error (condition) (error 'invalid-checkpoint :path pathname :cause condition)))))

(defun restore-world (pathname)
  (nth-value 0 (read-checkpoint pathname)))

(defun checkpoint-world (world pathname)
  "Publish the quiescent world, preserving a valid replaced file as PATHNAME.previous."
  (when (and (world-scratch world) (tx-overlay-ticket (world-scratch world)))
    (error "Cannot checkpoint an open transaction."))
  (validate-world world)
  (let* ((path (merge-pathnames pathname))
         (form (snapshot-world world))
         (prior (when (probe-file path)
                  (handler-case (nth-value 1 (read-checkpoint path))
                    (invalid-checkpoint () nil)))))
    (write-checkpoint-form form path
                           (when prior
                             (lambda () (write-checkpoint-form prior (previous-checkpoint-path path)))))
    path))
