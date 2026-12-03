(require :asdf)

(defparameter *root*
  (uiop:pathname-parent-directory-pathname (uiop:pathname-directory-pathname *load-truename*)))
(let ((*standard-output* *error-output*))
  (asdf:load-asd (merge-pathnames "rhg.asd" *root*))
  (asdf:load-system "rhg/probes"))

(defconstant +paired-cap+ 348653)
(defconstant +setup-limit+ 24000)
(defconstant +cell-limit+ 78000)
(defparameter *probe-seeds* '(701 702))
(defparameter *preview-seeds* '(703 704))

(defun collect-panel (source identity &optional preview)
  (let* ((rows nil)
         (budget (rhg.probes:make-probe-budget (* 4 +paired-cap+)))
         (result (rhg.probes:run-flat-rule-panel
                  source identity (if preview *preview-seeds* *probe-seeds*) budget
                  (if preview 170000 +setup-limit+) (if preview 30000 +cell-limit+)
                  (lambda (row) (push row rows)) :preview preview)))
    (append result (list :remaining (rhg.probes:probe-work-remaining budget) :rows (nreverse rows)))))

(defun authored-panel (&optional preview)
  (let* ((world (rhg.engine:make-flat-world :width 1 :height 1 :reserves '((0 32 40 0))))
         (actor (rhg.engine:install-ribbon world 0 (rhg.engine::token-vector #x41 #x51 #x25))))
    (rhg.probes::fixture-edit world nil (lambda (tx) (rhg.engine:tx-new-atom tx 0)))
    (collect-panel world (rhg.engine::ref-identity actor) preview)))

(defun first-native-candidate (measure)
  (let* ((config (rhg.config:read-config (merge-pathnames "configs/E02.sexp" *root*)))
         (world (rhg.engine:make-world config))
         (baseline (mapcar (lambda (rule) (getf rule :signature)) (rhg.engine:capture-rule-population world)))
         (stride (* rhg.engine:+fast-epoch-attempts+ rhg.engine::+fast-epochs-per-upkeep+)))
    (loop for epoch from 1 to 4
          do (rhg.engine:run-world world (* epoch stride))
             (let ((rule (find-if-not (lambda (entry) (member (getf entry :signature) baseline :test #'equal))
                                      (rhg.engine:capture-rule-population world))))
               (when rule
                 (return (list* :epoch epoch (funcall measure world (subseq (getf rule :record) 0 2))))))
          finally (return (list :status :no-nomination :planned 0 :complete 0)))))

(defun measure-work (function)
  (let ((meter (rhg.engine:make-work-meter)))
    (values (rhg.engine:call-with-work-meter meter function)
            (rhg.engine:work-meter-total meter))))

(defun profile-native-checkpoint (world identity)
  (multiple-value-bind (image capture) (measure-work (lambda () (rhg.engine::snapshot-world world)))
    (multiple-value-bind (copy copy-work) (measure-work (lambda () (rhg.engine::copy-checkpoint-state image)))
      (multiple-value-bind (fork restore) (measure-work (lambda () (rhg.engine::restore-snapshot copy)))
        (let* ((schedule (nth-value 1 (measure-work (lambda () (rhg.engine::ensure-schedule fork)))))
               (validate (nth-value 1 (measure-work (lambda () (rhg.engine:validate-world fork)))))
               (overhead (+ copy-work restore schedule validate)))
          (list :attempt (rhg.engine:world-attempt-clock world) :actor identity
                :checkpoint (rhg.engine::snapshot-checksum image)
                :capture-work capture :copy-work copy-work :restore-work restore
                :schedule-work schedule :validation-work validate
                :per-cell-overhead overhead :four-cell-minimum (+ capture (* 4 overhead))))))))

(with-standard-io-syntax
  (let ((arguments (uiop:command-line-arguments)))
    (write (cond ((null arguments)
                  (list :schema 1 :work-schema rhg.engine:+work-schema+ :cap +paired-cap+
                        :seeds *probe-seeds* :authored (authored-panel)
                        :native (first-native-candidate #'collect-panel)))
                 ((equal arguments '("profile"))
                  (list :schema 1 :work-schema rhg.engine:+work-schema+ :cap +paired-cap+
                        :native (first-native-candidate #'profile-native-checkpoint)))
                 ((equal arguments '("preview"))
                  (list :schema 1 :work-schema rhg.engine:+work-schema+ :cap +paired-cap+
                        :method :staged-preview :seeds *preview-seeds* :authored (authored-panel t)
                        :native (first-native-candidate (lambda (world identity)
                                                         (collect-panel world identity t)))))
                 (t (error "Expected no arguments, profile, or preview.")))
           :pretty nil))
  (terpri))
