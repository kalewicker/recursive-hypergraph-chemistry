(defpackage #:rhg.config
  (:use #:cl)
  (:export #:config-error #:read-config #:config-seed #:config-max-attempts))

(in-package #:rhg.config)

(define-condition config-error (error)
  ((reason :initarg :reason :reader config-error-reason))
  (:report (lambda (condition stream)
             (princ (config-error-reason condition) stream))))

(defstruct (config (:constructor %make-config (seed max-attempts)))
  (seed 0 :type rhg.util:u64 :read-only t)
  (max-attempts 0 :type rhg.util:u64 :read-only t))

(defparameter *field-types*
  '((:schema (eql 2))
    (:experiment (satisfies e00-p))
    (:initialization (eql :b0))
    (:seed rhg.util:u64)
    (:atoms (eql 0))
    (:matter (eql 0))
    (:tokens (eql 0))
    (:max-attempts rhg.util:u64)))

(defun e00-p (value)
  (equal value "E00"))

(defun invalid-config (format-string &rest arguments)
  (error 'config-error :reason (apply #'format nil format-string arguments)))

(defun parse-config (form)
  (let ((fields (make-hash-table :test #'eq)))
    ;; Rejecting duplicate keys also bounds traversal of cyclic input.
    (loop for rest = form then (cddr rest)
          until (null rest)
          do (unless (and (consp rest) (consp (cdr rest)))
               (invalid-config "Expected a property list with a value for each key."))
             (let* ((key (first rest))
                    (value (second rest))
                    (field (assoc key *field-types*)))
               (unless field
                 (invalid-config "Unknown manifest field."))
               (when (nth-value 1 (gethash key fields))
                 (invalid-config "Duplicate manifest field ~S." key))
               (unless (typep value (second field))
                 (invalid-config "Invalid value for ~S in the E00 empty-world profile." key))
               (setf (gethash key fields) value)))
    (dolist (field *field-types*)
      (unless (nth-value 1 (gethash (first field) fields))
        (invalid-config "Missing manifest field ~S." (first field))))
    (%make-config (gethash :seed fields) (gethash :max-attempts fields))))

(defun read-config (pathname)
  "Read and validate one literal E00 manifest."
  (with-open-file (stream pathname :direction :input :external-format :utf-8)
    (let ((*read-eval* nil)
          (*readtable* (copy-readtable nil))
          (*package* (find-package :rhg.config))
          (eof (gensym "EOF")))
      (handler-case
          (let ((form (read stream nil eof)))
            (when (eq form eof)
              (invalid-config "Manifest is empty."))
            (unless (eq (read stream nil eof) eof)
              (invalid-config "Expected a single manifest form."))
            (parse-config form))
        (reader-error ()
          (invalid-config "Could not read manifest as a literal S-expression."))
        (end-of-file ()
          (invalid-config "Incomplete manifest S-expression."))))))
