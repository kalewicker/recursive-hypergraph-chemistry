(defpackage #:rhg.cli
  (:use #:cl)
  (:export #:main))

(in-package #:rhg.cli)

(defun print-usage (stream)
  (format stream "Usage: sbcl --script scripts/rhg.lisp COMMAND~%~
                  ~2Ttest~%~
                  ~2Tvalidate MANIFEST~%~
                  ~2Trun --config MANIFEST [--checkpoint FILE]~%~
                  ~2Tresume --checkpoint FILE --until ATTEMPTS [--save FILE]~%~
                  ~2Tobserve --config MANIFEST [--until ATTEMPTS] [--run DIR]~%~
                  ~2Tobserve --checkpoint FILE [--until ATTEMPTS]~%~
                  ~2Ttrace --checkpoint FILE --until ATTEMPTS~%~
                  ~2Tinnovation --checkpoint FILE --until ATTEMPTS [--ancestry-attempts N]~%~
                  ~2Treport (--run DIR | --samples FILE)... [--output DIR]~%"))

(defun observe-simulation (option pathname options)
  (let ((limit nil) (run nil))
    (loop for (flag value) on options by #'cddr
          do (cond ((and value (equal flag "--until") (null limit))
                    (setf limit (parse-integer value)))
                   ((and value (equal option "--config") (equal flag "--run") (null run))
                    (setf run value))
                   (t (error "Invalid observe option ~S." flag))))
    (flet ((emit (report) (rhg.experiments:write-telemetry-record report *standard-output*)))
      (if (equal option "--config")
          (multiple-value-bind (config manifest) (rhg.config:read-config pathname)
            (let ((target (or limit (rhg.config:config-max-attempts config))))
              (if run
                  (progn
                    (rhg.experiments:record-telemetry-run config manifest target run)
                    (format t "Recorded ~D attempts in ~A.~%" target run))
                  (rhg.experiments:run-telemetry (rhg.engine:make-world config) target #'emit))))
          (let ((world (rhg.engine:restore-world pathname)))
            (rhg.experiments:run-telemetry world (or limit (rhg.engine:world-attempt-clock world)) #'emit))))))

(defun report-command (options)
  (let ((sources nil) (output nil))
    (loop for (flag argument) on options by #'cddr
          do (cond ((and argument (equal flag "--run")) (push (list :run argument) sources))
                   ((and argument (equal flag "--samples")) (push (list :samples argument) sources))
                   ((and argument (equal flag "--output") (null output)) (setf output argument))
                   (t (error "Invalid report option ~S." flag))))
    (unless output
      (unless (and (= (length sources) 1) (eq (caar sources) :run))
        (error "Use --output for multiple inputs or standalone samples."))
      (setf output (merge-pathnames "report/" (uiop:ensure-directory-pathname (cadar sources)))))
    (format t "Wrote report to ~A.~%"
            (rhg.experiments:write-telemetry-report (nreverse sources) output))))

(defun trace-checkpoint (pathname limit)
  (check-type limit rhg.util:u64)
  (let* ((world (rhg.engine:restore-world pathname))
         (start (rhg.engine:world-attempt-clock world)))
    (when (< limit start) (error "The trace limit precedes the checkpoint."))
    (flet ((emit (record) (rhg.experiments:write-telemetry-record record *standard-output*)))
      (let ((recorder (rhg.engine:call-with-lineage
                       world (lambda () (rhg.engine:run-world world limit))
                       :window 0 :emit #'emit)))
        (rhg.engine:validate-world world)
        (emit (list :type :lineage-summary :schema rhg.engine::+lineage-schema+
                    :start-attempt start :terminal-attempt (rhg.engine:world-attempt-clock world)
                    :events (rhg.engine:lineage-count recorder)))))))

(defun run-simulation (world experiment attempt-limit checkpoint)
  (let ((attempts (rhg.engine:run-world world attempt-limit)))
    (rhg.engine:validate-world world)
    (when checkpoint (rhg.engine:checkpoint-world world checkpoint))
    (if (equal experiment "E00")
        (format t "(:experiment ~S :attempts ~D :empty-active-world ~D :commits 0)~%"
                experiment attempts attempts)
        (format t "~S~%" (append (list :experiment experiment :attempts attempts
                               :fast-epochs (rhg.engine:world-fast-epoch world)
                               :upkeep (rhg.engine:world-upkeep-enabled-p world)
                               :upkeep-epochs (rhg.engine:world-upkeep-epoch world)
                               :decoder-mode (rhg.engine:world-decoder-mode world)
                               :editable-ribbons (rhg.engine:world-editable-ribbons-p world)
                               :ribbon-events (rhg.engine:world-ribbon-event-count world)
                               :maintenance (rhg.engine:world-maintenance world)
                               :active-anchors (rhg.engine:active-anchor-count world)
                               :hierarchy (rhg.engine:world-hierarchy-p world)
                               :interfaces (rhg.engine:world-interfaces-p world)
                               :scoped-attempts (rhg.engine:world-scoped-attempts world)
                               :containment-depth (rhg.engine:world-containment-depth world)
                               :inventory (multiple-value-list (rhg.engine:physical-inventory world))
                               :outcomes (rhg.engine:world-outcomes world))
                          (when (or (rhg.engine:world-calls-p world) (equal experiment "E03"))
                            (list :calls (rhg.engine:world-calls-p world)
                                  :cache (rhg.engine:world-cache-p world)
                                  :call-metrics (rhg.engine:world-call-metrics world))))))))

(defun main (arguments)
  (handler-case
      (destructuring-bind (&optional command option pathname &rest extra) arguments
        (cond
          ((and (equal command "test") (null option))
           (asdf:test-system "rhg"))
          ((and (equal command "validate") option (null pathname))
           (let ((config (rhg.config:read-config option)))
             (format t "Valid ~A manifest.~%" (rhg.config:config-experiment config))))
          ((and (equal command "run") (equal option "--config") pathname
                (or (null extra)
                    (and (= (length extra) 2) (equal (first extra) "--checkpoint"))))
           (let ((config (rhg.config:read-config pathname)))
             (run-simulation (rhg.engine:make-world config)
                             (rhg.config:config-experiment config)
                             (rhg.config:config-max-attempts config) (second extra))))
          ((and (equal command "resume") (equal option "--checkpoint") pathname
                (equal (first extra) "--until")
                (or (= (length extra) 2)
                    (and (= (length extra) 4) (equal (third extra) "--save"))))
           (let ((limit (parse-integer (second extra)))
                 (world (rhg.engine:restore-world pathname)))
             (check-type limit rhg.util:u64)
             (when (< limit (rhg.engine:world-attempt-clock world))
               (error "The resume limit precedes the checkpoint."))
             (run-simulation world :resumed limit (fourth extra))))
          ((and (equal command "observe") (member option '("--config" "--checkpoint") :test #'equal)
                pathname)
           (observe-simulation option pathname extra))
          ((and (equal command "trace") (equal option "--checkpoint") pathname
                (= (length extra) 2) (equal (first extra) "--until"))
           (trace-checkpoint pathname (parse-integer (second extra))))
          ((and (equal command "innovation") (equal option "--checkpoint") pathname
                (equal (first extra) "--until")
                (or (= (length extra) 2)
                    (and (= (length extra) 4) (equal (third extra) "--ancestry-attempts"))))
           (rhg.experiments:write-telemetry-record
            (rhg.experiments:run-innovation (rhg.engine:restore-world pathname)
                                            (parse-integer (second extra))
                                            :ancestry-attempts (if (fourth extra)
                                                                  (parse-integer (fourth extra))
                                                                  rhg.observer:+default-ancestry-attempts+))
            *standard-output*))
          ((equal command "report")
           (report-command (rest arguments)))
          ((and (equal command "--help") (null option))
           (print-usage *standard-output*))
          (t
           (print-usage *error-output*)
           (return-from main 2)))
        0)
    (error (condition)
      (format *error-output* "rhg: ~A~%" condition)
      1)))
