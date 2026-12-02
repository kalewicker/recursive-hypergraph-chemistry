(in-package #:rhg.engine)

(defconstant +lineage-schema+ 1)
(defconstant +lineage-read-limit+ 128)

(defstruct (lineage (:constructor make-lineage (world events-vector)))
  world
  events-vector
  rule-uses-p
  (count 0)
  (row-writers (make-hash-table :test #'eq :weakness :key))
  (code-writers (make-hash-table :test #'eq :weakness :key)))

(defstruct (lineage-transaction (:constructor make-lineage-transaction (recorder origin)))
  recorder
  origin
  reads
  rule-uses
  truncated-p
  rows
  carriers)

(defvar *lineage* nil)
(defvar *lineage-emit* nil)

(defun tracing-world-p (world)
  (and *lineage* (eq (lineage-world *lineage*) world)))

(defun lineage-events (recorder)
  "Return detached retained events in ascending ID order."
  (let* ((events (lineage-events-vector recorder))
         (capacity (length events))
         (count (lineage-count recorder)))
    (loop for index from (max 0 (- count capacity)) below count
          collect (copy-tree (aref events (mod index capacity))))))

(defun note-lineage-read (trace event kind identity path)
  (when event
    (let ((read (list :event event :kind kind :record identity :scope-path path)))
      (unless (member read (lineage-transaction-reads trace) :test #'equal)
        (if (>= (length (lineage-transaction-reads trace)) +lineage-read-limit+)
            (setf (lineage-transaction-truncated-p trace) t)
            (push read (lineage-transaction-reads trace)))))))

(defun note-lineage-vertex (trace row path)
  (when trace
    (let ((event (gethash row (lineage-row-writers (lineage-transaction-recorder trace)))))
      (when event
        (note-lineage-read trace event :vertex (ref-identity (vertex-handle row)) path)))))

(defun note-lineage-ribbon (trace row path)
  (when trace
    (let* ((carrier (vertex-carrier row))
           (writer (gethash carrier (lineage-code-writers (lineage-transaction-recorder trace)))))
      (when (and writer (= (car writer) (carrier-version carrier)))
        (note-lineage-read trace (cdr writer) :ribbon (carrier-identity row) path)))))

(defun trace-rule-uses-p (trace)
  (and trace (lineage-rule-uses-p (lineage-transaction-recorder trace))))

(defun note-lineage-rule-use (trace kind row path signature)
  (when signature
    (push (list :kind kind :record (carrier-identity row) :scope-path path :signature signature)
          (lineage-transaction-rule-uses trace))))

(defun publish-lineage (trace event)
  (let* ((recorder (lineage-transaction-recorder trace))
         (events (lineage-events-vector recorder))
         (capacity (length events))
         (id (incf (lineage-count recorder))))
    (dolist (row (lineage-transaction-rows trace))
      (setf (gethash row (lineage-row-writers recorder)) id))
    (dolist (carrier (lineage-transaction-carriers trace))
      (setf (gethash carrier (lineage-code-writers recorder))
            (cons (carrier-version carrier) id)))
    (setf (getf event :id) id)
    (when (plusp capacity)
      (setf (aref events (mod (1- id) capacity)) event))
    (when *lineage-emit*
      (funcall *lineage-emit* (copy-tree event)))))
