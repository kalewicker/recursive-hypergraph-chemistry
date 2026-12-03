(in-package #:rhg.probes)

(defun audit-relay-loss (checkpoint first-epoch terminal-epoch)
  "Replay a saved F18 relay and record the first missing required shell at an upkeep boundary."
  (check-type first-epoch rhg.util:u64)
  (check-type terminal-epoch rhg.util:u64)
  (unless (<= 0 (- terminal-epoch first-epoch) 20)
    (error "Relay loss audits cover up to 20 upkeep epochs."))
  (let* ((world (rhg.engine:restore-world checkpoint))
         (stride (* rhg.engine:+fast-epoch-attempts+ rhg.engine::+fast-epochs-per-upkeep+))
         (start (* first-epoch stride))
         (end (* terminal-epoch stride)))
    (check-type end rhg.util:u64)
    (unless (and (rhg.engine:world-upkeep-enabled-p world)
                 (= start (rhg.engine:world-attempt-clock world)))
      (error "The loss checkpoint must be at the detection epoch boundary with upkeep enabled."))
    (let* ((spec (f18-spec world))
           (outer (relay-spec-candidate spec))
           (inner (append outer (relay-spec-cut-path spec)))
           (initial-checksum (rhg.engine::snapshot-checksum (rhg.engine::snapshot-world world)))
           (loss nil))
      (validate-relay-spec world spec)
      (loop for epoch from (1+ first-epoch) to terminal-epoch
            do (rhg.engine:run-world world (* epoch stride))
               (unless loss
                 (let ((missing (cond ((null (resolve-path world outer :errorp nil)) outer)
                                      ((null (resolve-path world inner :errorp nil)) inner))))
                   (when missing (setf loss (list :epoch epoch :missing-shell-path missing))))))
      (rhg.engine:validate-world world)
      (list :checkpoint (namestring checkpoint) :opening-attempt start :terminal-attempt end
            :opening-checksum initial-checksum
            :terminal-checksum (rhg.engine::snapshot-checksum (rhg.engine::snapshot-world world))
            :required-shell-path inner :loss loss))))
