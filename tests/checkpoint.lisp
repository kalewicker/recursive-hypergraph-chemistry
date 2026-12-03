(in-package #:rhg.tests)

(defun invalid-checkpoint-p (path)
  (handler-case (progn (rhg.engine:restore-world path) nil)
    (rhg.engine::invalid-checkpoint () t)))

(defmacro with-checkpoint-test-path ((path) &body body)
  `(let* ((directory (uiop:ensure-directory-pathname
                      (sb-posix:mkdtemp (namestring (merge-pathnames "rhg-checkpoint-XXXXXX"
                                                                    (uiop:temporary-directory))))))
          (,path (merge-pathnames "world.sexp" directory)))
     (unwind-protect (progn ,@body)
       (uiop:delete-directory-tree directory :validate t))))

(defun test-checkpoint-rotation ()
  (let ((world (rhg.engine:make-flat-world)))
    (with-checkpoint-test-path (path)
      (let ((previous (rhg.engine::previous-checkpoint-path path)))
        (unwind-protect
             (progn
               (rhg.engine:checkpoint-world world path)
               (assert (not (probe-file previous)))
               (let ((initial (uiop:read-file-string path)))
                 (rhg.engine:run-world world 4096)
                 (rhg.engine:checkpoint-world world path)
                 (assert (string= initial (uiop:read-file-string previous)))
                 (assert (= 4096 (rhg.engine:world-attempt-clock (rhg.engine:restore-world path))))
                 (let ((invalid (rhg.engine::snapshot-world world)))
                   ;; A well-framed, correctly checksummed file with a bad schema
                   ;; must not displace the previous recoverable checkpoint.
                   (setf (car (last (car (last invalid)))) nil)
                   (rhg.engine::write-checkpoint-form invalid path))
                 (assert (invalid-checkpoint-p path))
                 (rhg.engine:run-world world 8192)
                 (rhg.engine:checkpoint-world world path)
                 (assert (string= initial (uiop:read-file-string previous)))
                 (assert (= 8192 (rhg.engine:world-attempt-clock (rhg.engine:restore-world path))))))
          (when (probe-file previous) (delete-file previous)))))))

(defun test-checkpoint-strict-input ()
  (let ((world (rhg.engine:make-flat-world)))
    (with-checkpoint-test-path (path)
      (dolist (mutate (list (lambda (form) (setf (fourth form) (expt 10 50)))
                            (lambda (form) (setf (ninth form) '((:no-match . 1))))
                            (lambda (form) (setf (nth 13 form) '(0)))
                            (lambda (form) (setf (first (car (last form))) :unknown-decoder))))
        (let ((form (rhg.engine::snapshot-world world)))
          (funcall mutate form)
          (rhg.engine::write-checkpoint-form form path)
          (assert (invalid-checkpoint-p path))))
      (dolist (text '("(0 #.(error \"must not run\"))" "(0 #1=(:rhg-ribbon-7 . #1#))"
                      "(0 #100000000(NIL))" "(0 ())"))
        (with-open-file (stream path :direction :output :if-exists :supersede)
          (write-line text stream))
        (assert (invalid-checkpoint-p path))))))

(defun run-checkpoint-tests ()
  (dolist (test '(test-checkpoint-rotation test-checkpoint-strict-input))
    (funcall test)
    (format t "~A passed.~%" test))
  (format t "M6 checkpoint persistence: 2 checks passed.~%"))
