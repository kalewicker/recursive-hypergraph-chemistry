(in-package #:rhg.observer)

(defparameter *response-modes* '(:isolated :in-situ))
(defparameter *response-arms* '(:intact :partitioned :sham))
(defparameter *response-stimuli* '(:none :pulse))

(defun response-cell-key (row)
  (list (getf row :seed) (getf row :mode) (getf row :arm) (getf row :stimulus)))

(defun validate-response-seeds (discovery confirmation)
  (let ((all (append discovery confirmation)))
    (unless (and (>= (length discovery) 2) (>= (length confirmation) 2)
                 (every (lambda (seed) (typep seed 'rhg.util:u64)) all)
                 (= (length (remove-duplicates all)) (length all)))
      (error "The discovery and confirmation blocks need at least two disjoint, distinct u64 seeds each."))))

(defun response-roster (seeds)
  (loop for seed in seeds append
        (loop for mode in *response-modes* append
              (loop for arm in *response-arms* append
                    (loop for stimulus in *response-stimuli*
                          collect (list seed mode arm stimulus))))))

(defun validate-response-cell (row horizon)
  (let ((key (response-cell-key row))
        (status (getf row :status))
        (attempts (getf row :attempts))
        (response (getf row :response))
        (latency (getf row :first-response-attempt)))
    (unless (and (or (null attempts) (typep attempts (list 'integer 0 horizon)))
                 (or (null latency) (and attempts (typep latency (list 'integer 1 attempts)))))
      (error "Invalid attempt count or latency for ~S." key))
    (case status
      (:complete
       (unless (and (eql attempts horizon)
                    (typep response 'bit)
                    (eql (getf row :stimulus-result)
                         (when (eq (fourth key) :pulse) :commit-ok))
                    (eq (= response 1) (not (null latency))))
         (error "Contradictory completed relay cell ~S." key)))
      ((:target-lost :stimulus-rejected :failed :unstarted)
       (when response (error "An incomplete relay cell has a response for ~S." key)))
      (otherwise (error "Unknown relay cell status ~S for ~S." status key)))))

(defun indexed-response-cells (rows keys horizon)
  (let ((index (make-hash-table :test #'equal)))
    (dolist (key keys) (setf (gethash key index) nil))
    (dolist (row rows)
      (let ((key (response-cell-key row)))
        (multiple-value-bind (prior planned-p) (gethash key index)
          (unless planned-p (error "Unexpected relay cell ~S." key))
          (when prior (error "Duplicate relay cell ~S." key))
          (validate-response-cell row horizon)
          (setf (gethash key index) row))))
    index))

(defun response-pattern (index seed arm)
  (loop for mode in *response-modes* append
        (loop for stimulus in *response-stimuli*
              collect (getf (gethash (list seed mode arm stimulus) index) :response))))

(defun response-repeatability (patterns)
  (let ((width (* (length *response-modes*) (length *response-stimuli*))))
    (cond ((loop for position below width
                 for values = (mapcar (lambda (pattern) (nth position pattern)) patterns)
                 thereis (and (member 0 values) (member 1 values)))
           :disagreement)
          ((some (lambda (pattern) (member nil pattern)) patterns) :indeterminate)
          (t :reproduced))))

(defun score-relay-response (rows discovery confirmation horizon)
  "Score registered F18-style relay response rows. Missing cells remain in the denominator."
  (check-type horizon (integer 1 4096))
  (validate-response-seeds discovery confirmation)
  (let* ((seeds (append discovery confirmation))
         (keys (response-roster seeds))
         (index (indexed-response-cells rows keys horizon))
         (patterns (mapcar (lambda (seed) (response-pattern index seed :intact)) seeds))
         (repeatability (response-repeatability patterns))
         (complete 0)
         (missing 0)
         (unobserved nil)
         (violations nil))
    (dolist (key keys)
      (destructuring-bind (seed mode arm stimulus) key
        (let* ((row (gethash key index))
               (status (getf row :status :missing))
               (expected (if (and (eq stimulus :pulse) (member arm '(:intact :sham))) 1 0)))
          (if (eq status :complete)
              (progn
                (incf complete)
                (unless (= expected (getf row :response))
                  (push (list :seed seed :mode mode :arm arm :stimulus stimulus
                              :expected expected :observed (getf row :response))
                        violations)))
              (progn
                (when (eq status :missing) (incf missing))
                (push (list :seed seed :mode mode :arm arm :stimulus stimulus :status status)
                      unobserved))))))
    (copy-tree
     (list :type :relay-response-summary :schema 1 :horizon horizon
           :discovery-seeds discovery :confirmation-seeds confirmation
           :class-axes (loop for mode in *response-modes* append
                             (loop for stimulus in *response-stimuli* collect (list mode stimulus)))
           :repeatability repeatability :class (when (eq repeatability :reproduced) (first patterns))
           :intact-by-seed (mapcar #'cons seeds patterns)
           :route-dependent-response (cond (violations :refuted) (unobserved :indeterminate) (t :supported))
           :planned (length keys) :complete complete :missing missing
           :incomplete (- (length keys) complete missing)
           :unobserved (nreverse unobserved) :contrast-violations (nreverse violations)))))
