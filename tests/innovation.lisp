(in-package #:rhg.tests)

(defun test-innovation-retention ()
  (let ((observer (rhg.observer:make-innovation-observer))
        ;; Deliberately share the digest. Full canonical bytes must distinguish the rules.
        (baseline '(:signature (1 2 0) :record (0 1 0)))
        (lasting '(:signature (1 2 1) :record (1 1 0)))
        (falling '(:signature (2 2 1) :record (2 1 0)))
        (censored '(:signature (3 2 1) :record (3 1 0)))
        (boundary '(:signature (4 2 1) :record (4 1 0))))
    (rhg.observer:observe-innovation observer (list baseline) 0 0 :baseline)
    (rhg.observer:observe-innovation observer (list baseline lasting falling) 1 0 :commit
                                    '(:id 1 :origin :endogenous))
    (loop for epoch from 1 to 100
          do (rhg.observer:observe-innovation
              observer
              (append (list baseline lasting)
                      (when (/= epoch 20) (list falling))
                      (when (>= epoch 99) (list censored))
                      (when (= epoch 100) (list boundary)))
              (* 16384 epoch) epoch (if (= epoch 100) :commit-and-upkeep :upkeep)
              (when (= epoch 100) '(:id 2 :origin :endogenous))))
    (let ((report (rhg.observer:innovation-report observer)))
      (assert (= 1 (getf report :baseline-signatures)))
      (assert (= 4 (getf report :new-signatures)))
      (destructuring-bind (initial kept lost late coincident) (getf report :rules)
        (assert (equal '((5 :baseline) (20 :baseline) (100 :baseline)) (getf initial :retention)))
        (assert (equal '((5 :retained) (20 :retained) (100 :retained)) (getf kept :retention)))
        (assert (equal '((5 :retained) (20 :lost) (100 :lost)) (getf lost :retention)))
        (assert (= 1 (getf lost :reappearances)))
        (assert (= 20 (getf (getf lost :first-loss) :upkeep-epoch)))
        (assert (equal '((5 :right-censored) (20 :right-censored) (100 :right-censored))
                       (getf late :retention)))
        (assert (eq :unresolved (getf (getf coincident :birth) :origin)))
        (assert (null (getf (getf coincident :birth) :event)))
        (assert (= 2 (getf (getf coincident :birth) :coincident-event)))))))

(defun test-innovation-generator-attribution ()
  (multiple-value-bind (world selector make-generator new-action seed latent destination)
      (generator-version-fixture)
    (let ((observer (rhg.observer:make-innovation-observer)))
      (rhg.observer:observe-innovation observer (rhg.engine:capture-rule-population world) 0 0 :baseline)
      (rhg.engine:call-with-lineage
       world
       (lambda ()
         (assert (eq :commit-ok (rhg.engine::ribbon-attempt
                                 world 0 seed selector (list selector latent make-generator))))
         (assert (eq :commit-ok (rhg.engine::ribbon-attempt
                                 world 0 latent selector (list selector destination new-action))))
         (assert (eq :stale-handle
                     (rhg.engine:transact world 0
                       (lambda (tx)
                         (assert (eq :staged (rhg.engine:tx-copy-slice tx seed destination selector 0)))
                         (rhg.engine:tx-flip tx nil)))))
         (assert (eq :commit-ok (rhg.engine::ribbon-attempt
                                 world 0 destination selector (list selector)))))
       :rule-uses t :window 0
       :emit (lambda (event)
               (rhg.observer:observe-innovation observer (rhg.engine:capture-rule-population world) 0 0
                                                :commit event)))
      (let* ((report (rhg.observer:innovation-report observer))
             (rules (getf report :rules))
             (downstream (find 2 rules :key (lambda (rule) (getf (getf rule :birth) :event)))))
        ;; The activated generator reproduces the seed's canonical rule.
        (assert (= 1 (getf report :new-signatures)))
        (assert (= 2 (getf report :baseline-signatures)))
        (assert (find 2 rules :key (lambda (rule) (getf rule :root-frames))))
        (assert (= 4 (getf report :observations)))
        (assert (eq :endogenous (getf (getf downstream :birth) :origin)))
        (assert (eq :edit-data (getf (getf (getf downstream :birth) :structural-ancestry) :operation)))
        (assert (= 1 (getf (first (getf (getf downstream :birth) :ribbon-reads)) :event)))
        (assert (= 3 (getf (getf downstream :first-execution) :event)))
        (assert (= 1 (getf downstream :root-frames)))
        (assert (every (lambda (rule) (zerop (getf rule :copy-slice-uses))) rules))))))

(defun test-innovation-call-and-splice ()
  (let* ((world (rhg.engine:make-flat-world :width 1 :height 1 :calls t :reserves '((0 120 100 0))))
         (atom (fixture-atom world 0 0)))
    (multiple-value-bind (caller first second)
        (rhg.engine::install-composition-witness world 0 :calls)
      (let* ((recorder
               (rhg.engine:call-with-lineage
                world
                (lambda ()
                  (assert (eq :commit-ok (rhg.engine::ribbon-attempt
                                          world 0 caller atom (list atom caller first second))))
                  (assert (eq :commit-ok (rhg.engine:transact world 0
                                           (lambda (tx) (rhg.engine:tx-copy-slice tx first second atom 0))))))
                :rule-uses t))
             (events (rhg.engine:lineage-events recorder))
             (call (getf (first events) :rule-uses))
             (splice (getf (second events) :rule-uses)))
        (assert (equal '(:root-frame :call :call) (mapcar (lambda (use) (getf use :kind)) call)))
        (assert (= 1 (length splice)))
        (assert (eq :copy-slice (getf (first splice) :kind)))
        (assert (equal (getf (first splice) :signature) (getf (second call) :signature)))))))

(defun test-innovation-ancestry-window ()
  (let ((observer (rhg.observer:make-innovation-observer :ancestry-attempts 10))
        (recent '(:signature (1 2 1) :record (1 1 0)))
        (later '(:signature (2 2 1) :record (2 1 0))))
    (rhg.observer:observe-innovation observer nil 100 0 :baseline)
    (flet ((commit (attempt id origin population parents &optional truncated)
             (rhg.observer:observe-innovation
              observer population attempt 0 :commit
              (list :id id :origin origin :dependencies-truncated truncated
                    :dependencies (mapcar (lambda (parent) (list :event parent)) parents)))))
      (commit 101 1 :perturbation nil nil)
      (commit 102 2 :fixture nil nil)
      (commit 105 3 :endogenous nil '(1 1))
      (commit 106 4 :endogenous nil '(1))
      (commit 107 5 :endogenous nil '(3 4) t)
      (commit 111 6 :endogenous (list recent) '(3 4 5))
      (commit 112 7 :endogenous (list recent later) '(6)))
    (let* ((report (rhg.observer:innovation-report observer))
           (rules (getf report :rules))
           (birth (getf (first rules) :birth))
           (inside (getf birth :observed-ancestry))
           (outside (getf (getf (second rules) :birth) :observed-ancestry)))
      (assert (= 10 (getf report :ancestry-attempts)))
      (assert (eq :endogenous (getf birth :origin)))
      (assert (eq :mixed (getf inside :observed-origin-mix)))
      (assert (= 101 (getf inside :from-attempt)))
      (assert (null (getf inside :capture-start-limited)))
      (assert (equal '(:event 1 :attempt 101) (getf inside :latest-perturbation)))
      (assert (equal '(:endogenous 3 :fixture 0 :perturbation 1 :unknown 0)
                     (getf inside :ancestor-origins)))
      (assert (= 4 (getf inside :ancestor-count)))
      (assert (= 3 (getf inside :observed-depth)))
      (assert (= 0 (getf inside :expired-parent-count)))
      (assert (= 1 (getf inside :truncated-event-count)))
      (assert (= 102 (getf outside :from-attempt)))
      (assert (eq :endogenous (getf outside :observed-origin-mix)))
      (assert (null (getf outside :latest-perturbation)))
      (assert (= 1 (getf outside :expired-parent-count)))
      (assert (= 1 (getf outside :truncated-event-count))))))

(defun test-innovation-perturbation-attribution ()
  (multiple-value-bind (world selector make-generator new-action seed latent destination)
      (generator-version-fixture)
    (declare (ignore seed))
    (let ((observer (rhg.observer:make-innovation-observer))
          (events nil))
      (rhg.observer:observe-innovation observer (rhg.engine:capture-rule-population world) 0 0 :baseline)
      (rhg.engine:call-with-lineage
       world
       (lambda ()
         (assert (eq :stale-handle
                     (rhg.engine:transact world 0 (lambda (tx) (rhg.engine:tx-flip tx nil))
                                          :lineage-origin :perturbation)))
         (assert (eq :commit-ok
                     (rhg.engine:transact
                      world 0 (lambda (tx) (rhg.engine:tx-edit-data tx latent selector make-generator 0))
                      :lineage-origin :perturbation)))
         (assert (eq :commit-ok (rhg.engine::ribbon-attempt
                                 world 0 latent selector (list selector destination new-action)))))
       :window 0 :rule-uses t
       :emit (lambda (event)
               (push event events)
               (rhg.observer:observe-innovation observer (rhg.engine:capture-rule-population world)
                                                0 0 :commit event)))
      (assert (equal '(:endogenous :perturbation) (mapcar (lambda (event) (getf event :origin)) events)))
      (let* ((report (rhg.observer:innovation-report observer))
             (rule (find 2 (getf report :rules) :key (lambda (entry) (getf (getf entry :birth) :event))))
             (birth (getf rule :birth))
             (ancestry (getf birth :observed-ancestry)))
        (assert (eq :endogenous (getf birth :origin)))
        (assert (getf ancestry :capture-start-limited))
        (assert (eq :mixed (getf ancestry :observed-origin-mix)))
        (assert (equal '(:event 1 :attempt 0) (getf ancestry :latest-perturbation)))
        (assert (= 1 (getf ancestry :observed-depth))))
      (assert (rhg.engine:validate-world world)))))

(defun test-innovation-replay-and-work ()
  (let* ((config (rhg.config:read-config (asdf:system-relative-pathname "rhg" "configs/E03.sexp")))
         (reference (rhg.engine:make-world config))
         (traced (rhg.engine:make-world config))
         (meter (rhg.engine:make-work-meter))
         (report (rhg.experiments:run-innovation traced 16384)))
    (rhg.engine:call-with-work-meter meter (lambda () (rhg.engine:run-world reference 16384)))
    (assert (equal (rhg.engine::snapshot-world traced) (rhg.engine::snapshot-world reference)))
    (assert (= (rhg.engine:work-meter-total meter) (getf report :simulation-work)))
    (assert (= (cdr (assoc :commit-ok (rhg.engine:world-outcomes reference))) (getf report :events)))
    (assert (= (getf report :events)
               (reduce #'+ (getf report :rules) :key (lambda (rule) (getf rule :root-frames)))))
    (assert (= (getf (rhg.engine:world-call-metrics reference) :committed-calls)
               (reduce #'+ (getf report :rules) :key (lambda (rule) (getf rule :calls)))))
    (assert (equal report (rhg.experiments:run-innovation (rhg.engine:make-world config) 16384)))))

(defun run-innovation-tests ()
  (dolist (test '(test-innovation-retention test-innovation-generator-attribution
                 test-innovation-call-and-splice test-innovation-ancestry-window
                 test-innovation-perturbation-attribution test-innovation-replay-and-work))
    (funcall test)
    (format t "~A passed.~%" test))
  (format t "M7 retained rule novelty: 6 checks passed.~%"))
