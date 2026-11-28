(defpackage #:rhg.cli
  (:use #:cl)
  (:export #:main))

(in-package #:rhg.cli)

(defun print-usage (stream)
  (format stream "Usage: sbcl --script scripts/rhg.lisp <test|validate MANIFEST|run --config MANIFEST>~%"))

(defun run-manifest (pathname)
  (let* ((config (rhg.config:read-config pathname))
         (world (rhg.engine:make-world config))
         (attempts (rhg.engine:run-world world (rhg.config:config-max-attempts config))))
    (rhg.engine:validate-world world)
    (format t "(:experiment ~S :attempts ~D :empty-active-world ~D :commits 0)~%"
            "E00" attempts attempts)))

(defun main (arguments)
  (handler-case
      (destructuring-bind (&optional command option pathname &rest extra) arguments
        (cond
          ((and (equal command "test") (null option))
           (asdf:test-system "rhg"))
          ((and (equal command "validate") option (null pathname))
           (rhg.config:read-config option)
           (format t "Valid E00 manifest.~%"))
          ((and (equal command "run") (equal option "--config") pathname (null extra))
           (run-manifest pathname))
          ((and (equal command "--help") (null option))
           (print-usage *standard-output*))
          (t
           (print-usage *error-output*)
           (return-from main 2)))
        0)
    (error (condition)
      (format *error-output* "rhg: ~A~%" condition)
      1)))
