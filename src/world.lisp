(in-package #:rhg.engine)

(defstruct (schedule (:constructor make-schedule (anchors candidates carriers)))
  anchors candidates carriers)

(defun neighborhood (world patch)
  (let ((width (world-width world))
        (height (world-height world)))
    (multiple-value-bind (y x) (floor patch width)
      (remove-duplicates
       (list patch
             (+ (* y width) (mod (1+ x) width))
             (+ (* y width) (mod (1- x) width))
             (+ (* (mod (1+ y) height) width) x)
             (+ (* (mod (1- y) height) width) x))))))

(defun rebuild-schedule (world)
  (let* ((size (length (world-patches world)))
         (residents (make-array size :initial-element nil))
         (executors (make-array size :initial-element nil))
         (candidates (make-array size :initial-element nil))
         (carriers (make-array size :initial-element nil))
         (rows (entity-table-rows (world-vertices world))))
    (loop for row across rows
          when row
            do (push (vertex-handle row) (aref residents (vertex-patch row)))
               (when (executable-carrier-p (vertex-carrier row))
                 (push (vertex-handle row) (aref executors (vertex-patch row)))))
    (flet ((nearby (buckets neighbors)
             (sort (loop for index in neighbors append (copy-list (aref buckets index)))
                   #'< :key #'handle-id)))
      (dotimes (index size)
        (let ((neighbors (neighborhood world index)))
          (setf (aref carriers index) (coerce (nearby executors neighbors) 'vector))
          (when (plusp (length (aref carriers index)))
            (setf (aref candidates index) (nearby residents neighbors))))))
    (make-schedule (coerce (loop for row across rows
                                 when (and row (plusp (length (aref carriers (vertex-patch row)))))
                                   collect (vertex-handle row))
                           'vector)
                   candidates carriers)))

(defun ensure-schedule (world)
  (or (world-schedule world)
      (setf (world-schedule world) (rebuild-schedule world))))

(defun active-anchor-count (world)
  (length (schedule-anchors (ensure-schedule world))))

(defun world-prng-state (world)
  (rhg.util:prng-state (world-prng world)))

(defun world-outcomes (world)
  (sort (loop for event being the hash-keys in (world-outcome-counts world) using (hash-value count)
              collect (cons event count))
        #'string< :key #'car))

(defun fixed-attempt (world payer self anchor candidates)
  (multiple-value-bind (tx status) (begin-tx world payer)
    (unless tx (return-from fixed-attempt status))
    (unwind-protect
         (let ((program (fixed-program (vertex-carrier (vertex-at world self)))))
           (unless program (return-from fixed-attempt :invalid-carrier))
           (multiple-value-bind (matches outcome)
               (collect-matches world payer program self anchor candidates)
             (unless matches (return-from fixed-attempt outcome))
             (let ((regs (nth (rhg.util:rng-below (world-prng world) (length matches)) matches)))
               (execute-fixed-program tx program regs)
               (commit-tx tx))))
      (abort-tx tx))))

(defun choose-attempt (world)
  (let* ((schedule (ensure-schedule world))
         (anchors (schedule-anchors schedule))
         (rng (world-prng world)))
    (if (zerop (length anchors))
        :empty-active-world
        (let* ((anchor (aref anchors (rhg.util:rng-below rng (length anchors))))
               (payer (vertex-patch (vertex-at world anchor)))
               (carriers (aref (schedule-carriers schedule) payer))
               (self (aref carriers (rhg.util:rng-below rng (length carriers)))))
          (values (fixed-attempt world payer self anchor (aref (schedule-candidates schedule) payer))
                  anchor self)))))

(defun step-world (world)
  "Advance one scheduler attempt. Additional values identify the anchor and carrier."
  (when (= (world-attempt-clock world) (1- (ash 1 64)))
    (error "Attempt clock is exhausted."))
  (when (and (world-scratch world) (tx-overlay-ticket (world-scratch world)))
    (error "Cannot step with an open transaction."))
  (incf (world-attempt-clock world))
  (multiple-value-bind (result anchor self) (choose-attempt world)
    (incf (gethash result (world-outcome-counts world) 0))
    (when (zerop (mod (world-attempt-clock world) +fast-epoch-attempts+))
      (incf (world-fast-epoch world))
      (run-fast-resource-epoch world)
      (when (and (world-upkeep-enabled-p world)
                 (zerop (mod (world-fast-epoch world) +fast-epochs-per-upkeep+)))
        (run-upkeep-epoch world)))
    (values result anchor self)))

(defun run-world (world attempt-limit)
  "Advance until the world's absolute attempt clock reaches ATTEMPT-LIMIT."
  (check-type attempt-limit rhg.util:u64)
  (loop while (< (world-attempt-clock world) attempt-limit)
        do (step-world world))
  (world-attempt-clock world))

(defun token-vector (&rest octets)
  (make-array (length octets) :element-type 'rhg.util:u8 :initial-contents octets))

(defparameter *s1-flip* (token-vector #x01 #x42 #x06 #x25 #x2C #x26 #x2C #x10 #x25))
(defparameter *s2-bond*
  (token-vector #x01 #x03 #x0A #x25 #x2C #x0A #x26 #x2C #x15 #x25 #x2C #x26 #x2C))

(defun make-e01-smoke-world (seed &key (fixed-ribbons t) (upkeep t) (sources :heterogeneous))
  (let ((world (make-flat-world :width 4 :height 4 :seed seed :upkeep upkeep
                 :reserves (loop for patch below 16 collect (list patch 80 192 320))))
        (rng (rhg.util:make-prng (rhg.util:derive-seed seed #x494E4954))))
    (dotimes (patch 16)
      (unless (eq :commit-ok
                  (transact world patch
                    (lambda (tx)
                      (dotimes (pair 8)
                        (multiple-value-bind (a-status a) (tx-new-atom tx (rhg.util:rng-below rng 2))
                          (assert (eq :staged a-status))
                          (multiple-value-bind (b-status b) (tx-new-atom tx (rhg.util:rng-below rng 2))
                            (assert (eq :staged b-status))
                            (when (< pair 4)
                              (assert (eq :staged (tx-add-edge tx (list a 0) (list b 0)))))))))))
        (error "E01 initializer could not build patch ~D." patch)))
    (let ((placements '(0 2 8 10)))
      (loop for patch across (world-patches world) for id from 0
            do (setf (patch-source-rate patch)
                     (ecase sources
                       (:heterogeneous (if (member id placements) 64 0))
                       (:uniform 16))))
      (when fixed-ribbons
        (dolist (patch placements)
          (install-ribbon world patch *s1-flip*)
          (install-ribbon world patch *s2-bond*))))
    (validate-world world)
    world))

(defun make-world (config)
  (let ((seed (rhg.config:config-seed config)))
    (if (string= "E00" (rhg.config:config-experiment config))
        (make-flat-world :seed seed :upkeep (rhg.config:config-upkeep-p config))
        (make-e01-smoke-world seed
                              :fixed-ribbons (eq :fixed-ribbons (rhg.config:config-initialization config))
                              :upkeep (rhg.config:config-upkeep-p config)
                              :sources (rhg.config:config-sources config)))))
