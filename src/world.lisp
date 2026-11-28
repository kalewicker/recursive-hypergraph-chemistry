(in-package #:rhg.engine)

(defun make-world (config)
  (make-flat-world :seed (rhg.config:config-seed config)))

(defun world-prng-state (world)
  (rhg.util:prng-state (world-prng world)))

(defun step-world (world)
  "Advance F00 by one attempt."
  (when (= (world-attempt-clock world) (1- (ash 1 64)))
    (error "Attempt clock is exhausted."))
  (incf (world-attempt-clock world))
  :empty-active-world)

(defun run-world (world attempt-limit)
  "Advance until the world's absolute attempt clock reaches ATTEMPT-LIMIT."
  (check-type attempt-limit rhg.util:u64)
  (loop while (< (world-attempt-clock world) attempt-limit)
        do (step-world world))
  (world-attempt-clock world))
