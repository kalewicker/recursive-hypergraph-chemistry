(in-package #:rhg.experiments)

(defconstant +run-status-schema+ 1)

(defun new-directory (path)
  (let ((directory (uiop:ensure-directory-pathname (merge-pathnames path))))
    (ensure-directories-exist (uiop:pathname-parent-directory-pathname directory))
    (handler-case (sb-posix:mkdir directory #o755)
      (sb-posix:syscall-error (condition)
        (if (= (sb-posix:syscall-errno condition) sb-posix:eexist)
            (error "Output directory already exists: ~A" directory)
            (error condition))))
    directory))

(defun publish-run-record (directory filename record)
  (uiop:with-temporary-file (:stream stream :pathname temporary :directory directory)
    (write-telemetry-record record stream)
    :close-stream
    (rename-file temporary (merge-pathnames filename directory))))

(defun write-run-status (directory state last-sample)
  (publish-run-record directory "status.sexp"
                      (list :schema +run-status-schema+ :state state :last-sampled-attempt last-sample)))

(defun record-telemetry-run (config manifest limit path)
  "Run the configured world once and save its manifest, samples, checkpoint, and status."
  (check-type limit rhg.util:u64)
  (let* ((effective (rhg.config:effective-manifest config manifest limit))
         (directory (new-directory path))
         (last-sample nil))
    (publish-run-record directory "manifest.sexp" effective)
    (handler-case
        (let ((world (rhg.engine:make-world config)))
          (let ((stream (open (merge-pathnames "samples.sexp" directory)
                              :direction :output :if-exists :error :external-format :utf-8)))
            (unwind-protect
                 (run-telemetry world limit
                   (lambda (sample)
                     (write-telemetry-record sample stream)
                     (finish-output stream)
                     (setf last-sample (getf sample :attempt))))
              ;; An abort-close can unlink a newly created file, including flushed rows.
              (close stream)))
          (let ((checkpoint (merge-pathnames "checkpoints/latest.sexp" directory)))
            (ensure-directories-exist checkpoint)
            (rhg.engine:checkpoint-world world checkpoint)))
      (error (condition)
        (write-run-status directory :failed last-sample)
        (error condition)))
    (write-run-status directory :complete last-sample)
    limit))

(defstruct report-input
  source kind experiment seed limit manifest status samples discarded-tail)

(defparameter *record-readtable*
  (let ((table (copy-readtable nil)))
    (set-macro-character #\# (lambda (stream character)
                               (declare (ignore stream character))
                               (error "Dispatch syntax is outside the report record format."))
                         nil table)
    table))

(defun read-record (line path number)
  (with-standard-io-syntax
    (let ((*read-eval* nil) (*readtable* *record-readtable*)
          (eof (gensym)))
      (with-input-from-string (stream line)
        (let ((record (read stream nil eof)))
          (unless (and (consp record) (eq (read stream nil eof) eof))
            (error "Expected one record in ~A at line ~D." path number))
          record)))))

(defun validate-sample (sample previous)
  (let ((attempt (getf sample :attempt))
        (schema (getf sample :schema))
        (outcomes (getf sample :outcomes))
        (commits (getf sample :commits)))
    (unless (eql schema rhg.observer:+telemetry-schema+)
      (error "Unsupported telemetry schema ~S." schema))
    (check-type attempt rhg.util:u64)
    (assert (eql (getf sample :fast-epoch) (floor attempt rhg.engine:+fast-epoch-attempts+)))
    (assert (and (every (lambda (row) (and (consp row) (keywordp (car row))
                                          (typep (cdr row) '(integer 1)))) outcomes)
                 (= (length outcomes) (length (remove-duplicates outcomes :key #'car)))
                 (= attempt (reduce #'+ outcomes :key #'cdr))
                 (eql commits (or (cdr (assoc :commit-ok outcomes)) 0))))
    (if previous
        (let ((interval (- attempt (getf previous :attempt)))
              (prior-outcomes (getf previous :outcomes)))
          (assert (and (plusp interval) (eql interval (getf sample :interval-attempts))
                       (eql (- commits (getf previous :commits)) (getf sample :interval-commits))))
          (dolist (entry prior-outcomes)
            (assert (>= (or (cdr (assoc (car entry) outcomes)) 0) (cdr entry)))))
        (assert (and (null (getf sample :interval-attempts)) (null (getf sample :interval-commits)))))))

(defun read-samples (path &key allow-tail allow-missing)
  (with-open-file (stream path :external-format :utf-8 :if-does-not-exist (if allow-missing nil :error))
    (when stream
      (let ((samples nil) (discarded nil))
        (loop for number from 1
              do (multiple-value-bind (line unterminated) (read-line stream nil nil)
                   (unless line (return))
                   (when (and unterminated allow-tail)
                     (setf discarded t)
                     (return))
                   (when unterminated
                     (error "Unterminated telemetry record in ~A at line ~D." path number))
                   (let ((sample (read-record line path number)))
                     (validate-sample sample (first samples))
                     (push sample samples))))
        (values (nreverse samples) discarded)))))

(defun read-run-status (path)
  (with-open-file (stream path :external-format :utf-8 :if-does-not-exist nil)
    (if stream
        (let ((status (read-record (read-line stream) path 1)))
          (assert (and (null (read-line stream nil nil))
                       (eql (getf status :schema) +run-status-schema+)
                       (member (getf status :state) '(:complete :failed))
                       (typep (getf status :last-sampled-attempt) '(or null rhg.util:u64))))
          status)
        '(:state :incomplete))))

(defun validate-recorded-schedule (samples limit status)
  (let ((expected 0)
        (stride (* +telemetry-fast-epochs+ rhg.engine:+fast-epoch-attempts+))
        (last-attempt nil))
    (dolist (sample samples)
      (let ((attempt (getf sample :attempt)))
        (assert (and expected (= attempt expected)))
        (setf last-attempt attempt
              expected (when (< attempt limit) (min limit (* stride (1+ (floor attempt stride))))))))
    (when (eq (getf status :state) :complete)
      (assert (and (eql last-attempt limit) (eql last-attempt (getf status :last-sampled-attempt)))))))

(defun read-recorded-run (source)
  (let ((directory (uiop:ensure-directory-pathname source)))
    (multiple-value-bind (config manifest) (rhg.config:read-config (merge-pathnames "manifest.sexp" directory))
      (let* ((status (read-run-status (merge-pathnames "status.sexp" directory)))
             (state (getf status :state))
             (partial (not (eq state :complete)))
             (limit (rhg.config:config-max-attempts config)))
        (multiple-value-bind (samples discarded)
            (read-samples (merge-pathnames "samples.sexp" directory) :allow-tail partial :allow-missing partial)
          (validate-recorded-schedule samples limit status)
          (make-report-input :source source :kind :recorded :experiment (rhg.config:config-experiment config)
                             :seed (rhg.config:config-seed config) :limit limit :manifest manifest
                             :status state :samples samples :discarded-tail discarded))))))

(defun read-legacy-samples (source)
  (multiple-value-bind (samples discarded) (read-samples source :allow-tail t)
    (make-report-input :source source :kind :samples :status :unverified
                       :samples samples :discarded-tail discarded)))
