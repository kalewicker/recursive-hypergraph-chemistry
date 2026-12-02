(defpackage #:rhg.experiments
  (:use #:cl)
  (:export #:run-telemetry #:run-innovation #:write-telemetry-record #:record-telemetry-run
           #:write-telemetry-report #:+telemetry-fast-epochs+))

(in-package #:rhg.experiments)

(defconstant +telemetry-fast-epochs+ 25)

(defun write-telemetry-record (record stream)
  (with-standard-io-syntax
    (write record :stream stream :pretty nil)
    (terpri stream)))

(defun run-telemetry (world limit emit)
  "Emit the starting, scheduled, and terminal Stage 1 reports for this segment."
  (check-type limit rhg.util:u64)
  (let ((start (rhg.engine:world-attempt-clock world))
        (stride (* +telemetry-fast-epochs+ rhg.engine:+fast-epoch-attempts+))
        (prior nil))
    (when (< limit start) (error "The telemetry limit precedes the starting attempt."))
    (labels ((sample (&optional traffic recycled)
               (setf prior (rhg.observer:observe
                            (rhg.engine:capture-world world) :previous prior
                            :boundary-traffic (when traffic (rhg.engine:boundary-traffic-values traffic))
                            :recycled-energy recycled))
               (funcall emit (copy-tree prior))))
      (sample)
      (loop for clock = start then target
            while (< clock limit)
            for target = (min limit (* stride (1+ (floor clock stride))))
            do (let ((traffic (rhg.engine:make-boundary-traffic)) (recycled 0))
                 (loop repeat (- target clock)
                       do (incf recycled (nth-value 4 (rhg.engine:step-world world :boundary-traffic traffic))))
                 (sample traffic recycled)))))
  (rhg.engine:world-attempt-clock world))
