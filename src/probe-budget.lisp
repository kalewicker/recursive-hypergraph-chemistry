(in-package #:rhg.probes)

(defstruct (probe-budget (:constructor %make-probe-budget (capacity)))
  (capacity 0 :type (integer 0) :read-only t)
  (spent 0 :type (integer 0))
  (reserved 0 :type (integer 0))
  (lock (sb-thread:make-mutex :name "probe budget") :read-only t))

(defun make-probe-budget (measured-production-work)
  (check-type measured-production-work (integer 0))
  (%make-probe-budget (floor measured-production-work 4)))

(defun unreserved-work (budget)
  (- (probe-budget-capacity budget) (probe-budget-spent budget) (probe-budget-reserved budget)))

(defun probe-work-remaining (budget)
  (sb-thread:with-mutex ((probe-budget-lock budget)) (unreserved-work budget)))

(defun reserve-panel-work (budget request)
  (sb-thread:with-mutex ((probe-budget-lock budget))
    (let ((available (unreserved-work budget)))
      (when (<= request available)
        (incf (probe-budget-reserved budget) request)
        (return-from reserve-panel-work (values t available)))
      (values nil available))))

(defun settle-panel-work (budget reservation spent)
  (assert (<= 0 spent reservation))
  (sb-thread:with-mutex ((probe-budget-lock budget))
    (decf (probe-budget-reserved budget) reservation)
    (incf (probe-budget-spent budget) spent)))

(defstruct structure-work-limits
  (setup 1 :type (integer 1) :read-only t)
  (isolated 1 :type (integer 1) :read-only t)
  (in-situ 1 :type (integer 1) :read-only t)
  (child-pair 1 :type (integer 1) :read-only t))

(defun structure-job-limit (limits mode arm)
  (cond ((eq arm :child-pair) (structure-work-limits-child-pair limits))
        ((eq mode :isolated) (structure-work-limits-isolated limits))
        (t (structure-work-limits-in-situ limits))))

(defun measure-production-work (checkpoint attempts)
  "Measure the specified simulation segment starting from a saved state."
  (check-type attempts rhg.util:u64)
  (let ((world (rhg.engine:restore-world checkpoint))
        (meter (rhg.engine:make-work-meter)))
    (rhg.engine:call-with-work-meter meter
      (lambda () (rhg.engine:run-world world (+ (rhg.engine:world-attempt-clock world) attempts))))
    (rhg.engine:validate-world world)
    meter))

(defun run-metered-structure-panel (checkpoint seeds limits budget emit emit-work)
  "Reserve all fixture jobs before reading the checkpoint. Record work even for exhausted jobs."
  (validate-probe-seeds seeds)
  (let ((reservation (structure-work-limits-setup limits))
        (scheduled 0) (used 0) (completed 0) (indeterminate nil)
        (source nil) (image nil) (spec nil))
    (each-structure-job seeds (lambda (seed mode arm stimulus)
                                (declare (ignore seed stimulus))
                                (incf reservation (structure-job-limit limits mode arm))
                                (incf scheduled (if (eq arm :child-pair) 2 1))))
    (multiple-value-bind (admitted available) (reserve-panel-work budget reservation)
      (unless admitted
        (funcall emit-work (list :phase :admission :status :unaffordable :limit reservation
                                 :available available :expected-rows scheduled))
        (return-from run-metered-structure-panel (values :unaffordable 0)))
      (unwind-protect
           (labels ((meter-job (phase tags limit run)
                      (let ((meter (rhg.engine:make-work-meter limit))
                            (status :error) (rows 0) (rejected nil))
                        (unwind-protect
                             (handler-case
                                 (progn
                                   (rhg.engine:call-with-work-meter meter
                                     (lambda ()
                                       (funcall run
                                         (lambda (row)
                                           (funcall emit row)
                                           (incf completed)
                                           (incf rows)
                                           (unless (eq :complete (getf row :status))
                                             (setf indeterminate t))))))
                                   (setf status :complete))
                               (rhg.engine:work-exhausted (condition)
                                 (setf status :exhausted indeterminate t
                                       rejected (rhg.engine::work-exhausted-kind condition))))
                          (incf used (rhg.engine:work-meter-total meter))
                          (funcall emit-work
                                   (append (list :phase phase :status status :limit limit
                                                 :work (rhg.engine:work-meter-total meter) :rows rows
                                                 :rejected rejected)
                                           tags (rhg.engine:work-counts meter))))
                        status)))
             (funcall emit-work (list :phase :admission :status :reserved :limit reservation
                                      :available available :expected-rows scheduled))
             (when (eq :complete
                       (meter-job :setup nil (structure-work-limits-setup limits)
                         (lambda (emit-row)
                           (declare (ignore emit-row))
                           (setf source (rhg.engine:restore-world checkpoint)
                                 image (rhg.engine::snapshot-world source)
                                 spec (f18-control-spec source))
                           (validate-relay-spec source spec))))
               (each-structure-job seeds
                 (lambda (seed mode arm stimulus)
                   (meter-job :job (list :seed seed :mode mode :arm arm :stimulus stimulus
                                         :expected-rows (if (eq arm :child-pair) 2 1))
                              (structure-job-limit limits mode arm)
                              (lambda (emit-row)
                                (execute-structure-job source image spec seed mode arm stimulus emit-row))))))
             (let ((status (if indeterminate :indeterminate :complete)))
               (funcall emit-work (list :phase :panel :status status :limit reservation :work used
                                        :rows completed :expected-rows scheduled))
               (values status used)))
        (settle-panel-work budget reservation used)))))
