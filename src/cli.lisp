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
                  ~2Tobserve (--config MANIFEST | --checkpoint FILE) [--until ATTEMPTS]~%"))

(defun observe-simulation (option pathname limit)
  (multiple-value-bind (world default-limit)
      (if (equal option "--config")
          (let ((config (rhg.config:read-config pathname)))
            (values (rhg.engine:make-world config) (rhg.config:config-max-attempts config)))
          (let ((restored (rhg.engine:restore-world pathname)))
            (values restored (rhg.engine:world-attempt-clock restored))))
    (rhg.experiments:run-telemetry
     world (if limit (parse-integer limit) default-limit)
     (lambda (report)
       (with-standard-io-syntax
         (write report :pretty nil)
         (terpri))))))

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
                pathname (or (null extra) (and (= (length extra) 2) (equal (first extra) "--until"))))
           (observe-simulation option pathname (second extra)))
          ((and (equal command "--help") (null option))
           (print-usage *standard-output*))
          (t
           (print-usage *error-output*)
           (return-from main 2)))
        0)
    (error (condition)
      (format *error-output* "rhg: ~A~%" condition)
      1)))
