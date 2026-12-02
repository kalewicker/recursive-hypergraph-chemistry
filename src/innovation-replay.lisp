(in-package #:rhg.experiments)

(defun completed-upkeep-epochs (world)
  (if (rhg.engine:world-upkeep-enabled-p world) (rhg.engine:world-upkeep-epoch world) 0))

(defun run-innovation (world limit &key (ancestry-attempts rhg.observer:+default-ancestry-attempts+))
  "Replay to LIMIT and return a retained rule novelty report scoped to this interval."
  (check-type limit rhg.util:u64)
  (let* ((start (rhg.engine:world-attempt-clock world))
         (upkeep (completed-upkeep-epochs world))
         (observer (rhg.observer:make-innovation-observer :ancestry-attempts ancestry-attempts))
         (meter (rhg.engine:make-work-meter))
         (event nil))
    (when (< limit start) (error "The innovation limit precedes the starting attempt."))
    (labels ((observe-state (phase)
               (rhg.observer:observe-innovation observer (rhg.engine:capture-rule-population world)
                                                (rhg.engine:world-attempt-clock world) upkeep phase event))
             (replay ()
               (rhg.engine:call-with-work-meter
                meter
                (lambda ()
                  (loop while (< (rhg.engine:world-attempt-clock world) limit)
                        do (setf event nil)
                           (rhg.engine:step-world world)
                           (let* ((next (completed-upkeep-epochs world))
                                  (upkeep-p (> next upkeep)))
                             (setf upkeep next)
                             (cond ((and event upkeep-p) (observe-state :commit-and-upkeep))
                                   (event (observe-state :commit))
                                   (upkeep-p (observe-state :upkeep))
                                   ((= limit (rhg.engine:world-attempt-clock world))
                                    (observe-state :terminal)))))))))
      (observe-state :baseline)
      (let* ((lineage
               (rhg.engine:call-with-lineage
                world #'replay :window 0 :rule-uses t :emit (lambda (record) (setf event record))))
             (report (rhg.observer:innovation-report observer))
             (work (rhg.engine:work-meter-total meter)))
        (rhg.engine:validate-world world)
        (append (list :type :innovation-summary :schema 1
                      :start-attempt start :terminal-attempt limit :events (rhg.engine:lineage-count lineage)
                      :work-schema rhg.engine:+work-schema+ :simulation-work work
                      :new-signatures-per-work (when (plusp work)
                                                 (/ (getf report :new-signatures) work)))
                report)))))
