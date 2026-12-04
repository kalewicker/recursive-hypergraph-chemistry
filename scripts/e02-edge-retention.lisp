(require :asdf)

(defparameter *root*
  (uiop:pathname-parent-directory-pathname (uiop:pathname-directory-pathname *load-truename*)))
(let ((*standard-output* *error-output*))
  (asdf:load-asd (merge-pathnames "rhg.asd" *root*))
  (asdf:load-system "rhg/probes"))

(defconstant +stride+ (* rhg.engine:+fast-epoch-attempts+ rhg.engine::+fast-epochs-per-upkeep+))
(defconstant +cap+ 347170)
(defconstant +matter-cap+ 1200000)
(defconstant +seed+ 102)
(defconstant +payer+ 10)
(defconstant +digest+ 10397578543440268790)
(defparameter *identity* '(284 1))

;; Attempt, anchor, active tokens, authored partner, descendant partner.
(defparameter *witnesses*
  '((49180 (174 1) 21 (154 1) (164 1))
    (78015 (169 1) 14 (103 1) (100 1))
    (233518 (175 1) 6 (98 1) (100 1))))

;; Follow-up attempt, original opening checksum, source matcher state.
(defparameter *matter-checkpoints*
  '((376860 12080996779020384997 18060865320797960025)
    (405695 1338595275470681841 11628869588517703926)
    (561198 4068737514704111905 17533513374244823207)))

;; Native attempt, anchor, S2-BOND partner. The descendant chose (100 1) in all five.
(defparameter *baseline-witnesses*
  '((438327 (162 1) (97 1))
    (450596 (175 1) (105 1))
    (458820 (171 1) (105 1))
    (475137 (170 1) (106 1))
    (557220 (174 1) (101 1))))

(defun checkpoint-checksum (world)
  (rhg.engine::snapshot-checksum (rhg.engine::snapshot-world world)))

(defun carrier-at (world actor)
  (when actor (rhg.engine::vertex-carrier (rhg.engine::vertex-at world actor))))

(defun port-zero-partner (anchor event)
  (destructuring-bind (&optional edit &rest other-edits) (getf event :edge-effects)
    (let ((ends (getf (getf edit :after) :endpoints)))
      (when (and (null other-edits) (null (getf edit :before)) (= (length ends) 2)
                 (every (lambda (end) (eql (second end) 0)) ends)
                 (find anchor ends :key #'first :test #'equal))
        (first (find-if-not (lambda (end) (equal anchor (first end))) ends))))))

(defun preview-edge (world payer actor anchor contacts replacement)
  (multiple-value-bind (outcome event)
      (rhg.probes::preview-flat-comparison world payer actor anchor contacts replacement)
    (rhg.engine::charge-work :readouts (+ 1 (length (getf event :edge-effects))))
    (list :outcome outcome :partner (port-zero-partner (rhg.engine::ref-identity anchor) event))))

(defun compare-pair (world payer actor anchor contacts authored)
  (let ((replacement (rhg.probes::make-flat-comparison-carrier (carrier-at world actor) authored)))
    (unless replacement (return-from compare-pair (list :status :baseline-unavailable)))
    (list :status :compared :authored (preview-edge world payer actor anchor contacts replacement)
          :descendant (preview-edge world payer actor anchor contacts nil))))

(defun response-class (pair expected-authored expected-descendant)
  (let ((authored (getf (getf pair :authored) :partner))
        (descendant (getf (getf pair :descendant) :partner)))
    (cond ((not (eq (getf pair :status) :compared)) (getf pair :status))
          ((and (equal authored expected-authored) (equal descendant expected-descendant)) :same-partners)
          ((or (null authored) (null descendant)) :not-reproduced)
          ((equal authored descendant) :no-contrast)
          (t :changed-partners))))

(defun follow-up (world actor signature witness source authored)
  (destructuring-bind (attempt anchor-id floor expected-authored expected-descendant) witness
    (declare (ignore attempt))
    (let* ((anchor-row (rhg.probes::flat-primitive-row world anchor-id))
           (body (carrier-at world actor))
           (current-signature (when body (rhg.engine::current-rule-signature world body))))
      (cond ((null body) (list :status :candidate-unavailable))
            ((not (equal current-signature signature)) (list :status :signature-changed))
            ((null anchor-row) (list :status :anchor-unavailable))
            ((/= (rhg.engine::vertex-patch anchor-row) +payer+) (list :status :anchor-moved))
            ((not (eq (getf source :status) :compared)) (list :status :source-unavailable))
            (t
             (let* ((anchor (rhg.engine::vertex-handle anchor-row))
                    (contacts (aref (rhg.engine::schedule-candidates (rhg.engine::ensure-schedule world)) +payer+))
                    (pool (aref (rhg.engine::world-patches world) +payer+))
                    (active (rhg.engine::patch-active pool))
                    (spent (rhg.engine::patch-spent pool))
                    (rng (rhg.engine::world-prng world))
                    (rng-state (rhg.util:prng-state rng))
                    (incidence (rhg.probes::flat-anchor-incidence world anchor)))
               (unwind-protect
                    (let* ((funding (rhg.probes::fund-flat-preview world +payer+ floor))
                           (pair (if (eq (getf funding :status) :funded)
                                     (progn (setf (rhg.util:prng-state rng) (getf source :matcher))
                                            (compare-pair world +payer+ actor anchor contacts authored))
                                     (list :status :insufficient-spent))))
                      (list :status (response-class pair expected-authored expected-descendant)
                            :funding funding :anchor-incidence incidence :contact-count (length contacts) :pair pair))
                 (setf (rhg.util:prng-state rng) rng-state
                       (rhg.engine::patch-active pool) active
                       (rhg.engine::patch-spent pool) spent))))))))

(defun matter-donor (world)
  (let ((local (rhg.engine::neighborhood world +payer+)))
    (loop for pool across (rhg.engine::world-patches world) for index from 0
          do (rhg.engine::charge-work :readouts)
          when (and (not (member index local)) (plusp (rhg.engine::patch-matter pool)))
            return index)))

(defun matter-follow-up (world actor signature witness source authored)
  (declare (ignore actor))
  (destructuring-bind (attempt checksum matcher)
      (assoc (1+ (rhg.engine:world-attempt-clock world)) *matter-checkpoints*)
    (declare (ignore attempt))
    (let ((opening (rhg.engine::snapshot-world world)))
      (assert (= checksum (rhg.engine::snapshot-checksum opening)))
      (assert (= matcher (getf source :matcher)))
      (let* ((fork (rhg.engine::restore-snapshot opening))
             (target (first (rhg.probes::resolve-path fork (list *identity*))))
             (patches (rhg.engine::world-patches fork))
             (payer (aref patches +payer+)))
        (assert (and (zerop (rhg.engine::patch-matter payer))
                     (>= (rhg.engine::patch-active payer) (third witness))))
        (let* ((control (follow-up fork target signature witness source authored))
               (pair (getf control :pair))
               (donor-index (matter-donor fork)))
          (assert (and (eq (getf (getf pair :authored) :outcome) :no-matter)
                       (eq (getf (getf pair :descendant) :outcome) :no-matter)))
          (if (null donor-index)
              (list :status :donor-unavailable :control control)
              (let* ((donor (aref patches donor-index))
                     (before (rhg.engine::patch-matter donor)))
                (rhg.engine::charge-work :edits 2)
                (decf (rhg.engine::patch-matter donor))
                (incf (rhg.engine::patch-matter payer))
                (rhg.engine:validate-world fork)
                (let ((treatment (follow-up fork target signature witness source authored)))
                  (list :status (getf treatment :status) :control control :treatment treatment
                        :transfer (list :donor donor-index :donor-before before
                                        :donor-after (rhg.engine::patch-matter donor)
                                        :payer +payer+ :payer-before 0 :payer-after (rhg.engine::patch-matter payer)))))))))))

(defun run-follow-ups (world &key (cap +cap+) (follow-up-function #'follow-up) (type :e02-edge-retention))
  (let* ((actor (first (rhg.probes::resolve-path world (list *identity*))))
         (authored (coerce (rhg.engine:ribbon-bytes world actor) 'list))
         (meter (rhg.engine:make-work-meter cap))
         (sources (make-hash-table))
         (rows nil) (signature nil) (first-change nil) (exhausted nil) (epoch-24 nil))
    (labels ((sample (function)
               (if exhausted (list :status :unstarted)
                   (handler-case (rhg.engine:call-with-work-meter meter function)
                     (rhg.engine:work-exhausted ()
                       (setf exhausted t)
                       (list :status :work-exhausted)))))
             (live-actor () (first (rhg.probes::resolve-path world (list *identity*) :errorp nil)))
             (live-signature ()
               (let ((body (carrier-at world (live-actor))))
                 (when body (rhg.engine::current-rule-signature world body))))
             (observe-source (witness opening)
               (destructuring-bind (attempt anchor-id active authored-partner descendant-partner) witness
                 (lambda (payer selected anchor contacts)
                   (assert (= attempt (rhg.engine:world-attempt-clock world)))
                   (assert (and (= payer +payer+) (eq selected (live-actor))
                                (equal signature (live-signature))
                                (equal anchor-id (rhg.engine::ref-identity anchor))
                                (= active (nth-value 1 (rhg.engine:patch-balances world payer)))))
                   (let* ((matcher (rhg.util:prng-state (rhg.engine::world-prng world)))
                          (pair (sample (lambda () (compare-pair world payer selected anchor contacts authored)))))
                     (when (eq (getf pair :status) :compared)
                       (assert (eq :same-partners (response-class pair authored-partner descendant-partner))))
                     (setf (gethash attempt sources) (append (list :opening-checksum opening :matcher matcher) pair)))))))
      (loop for attempt from 1 to (* 35 +stride+)
            for source = (assoc attempt *witnesses*)
            for witness = (assoc (- attempt (* 20 +stride+)) *witnesses*)
            do (when witness
                 (let* ((original (gethash (first witness) sources))
                        (opening (checkpoint-checksum world))
                        (result (sample (lambda () (funcall follow-up-function world (live-actor) signature
                                                            witness original authored)))))
                   (assert (= opening (checkpoint-checksum world)))
                   (push (list :source-witness witness :source original :follow-up-attempt attempt
                               :opening-checksum opening :first-signature-change first-change :follow-up result) rows)))
               (let ((actual (rhg.engine:step-world
                              world :observe-root-proposal
                              (when source (observe-source source (checkpoint-checksum world))))))
                 (when source
                   (assert (and (gethash attempt sources) (eq actual :commit-ok)))))
               (when (zerop (mod attempt +stride+))
                 (let ((epoch (rhg.engine:world-upkeep-epoch world)))
                   (cond ((= epoch 3)
                          (setf signature (live-signature))
                          (assert (eql +digest+ (first signature))))
                         ((and signature (null first-change) (not (equal signature (live-signature))))
                          (setf first-change epoch)))
                   (when (= epoch 24)
                     (setf epoch-24 (checkpoint-checksum world))
                     (assert (= epoch-24 6490699989516639969)))))))
    (rhg.engine:validate-world world)
    (list :type type :schema 1 :work-schema rhg.engine:+work-schema+ :seed +seed+
          :identity *identity* :payer +payer+ :signature signature :authored authored :rows (nreverse rows)
          :exhausted exhausted :work (rhg.engine:work-meter-total meter) :cap cap
          :epoch-24-checksum epoch-24 :first-signature-change first-change
          :terminal-attempt (rhg.engine:world-attempt-clock world) :terminal-checksum (checkpoint-checksum world))))

(defun native-signature (world)
  (let ((body (carrier-at world (first (rhg.probes::resolve-path world (list *identity*) :errorp nil)))))
    (when body (rhg.engine::current-rule-signature world body))))

(defun native-edge-partner (row actual event)
  (when (eq actual :commit-ok)
    (assert (and event (null (getf event :scope-path))
                 (equal *identity* (subseq (getf event :actor) 0 2))
                 (= (getf row :attempt) (getf event :attempt))
                 (= (getf row :payer) (getf event :payer))
                 (equal (getf row :anchor) (getf event :anchor))))
    (port-zero-partner (getf row :anchor) event)))

(defun record-native-proposal (row actual event)
  (let* ((partner (native-edge-partner row actual event))
         (pair (getf row :pair))
         (descendant (getf pair :descendant))
         (authored-partner (getf (getf pair :authored) :partner)))
    (when (eq :compared (getf pair :status))
      (let ((outcome (getf descendant :outcome)))
        (assert (eq actual (if (eq outcome :would-commit) :commit-ok outcome)))
        (assert (equal partner (getf descendant :partner)))))
    (append row (list :actual actual :native-partner partner
                      :contrast (and partner authored-partner (not (equal partner authored-partner)))))))

(defun run-native-window (world &key (opening-epoch 23) (terminal-epoch 35)
                                   (comparison #'compare-pair) (type :e02-edge-native))
  (let* ((actor (first (rhg.probes::resolve-path world (list *identity*))))
         (authored (coerce (rhg.engine:ribbon-bytes world actor) 'list))
         (meter (rhg.engine:make-work-meter +cap+))
         (start (1+ (* opening-epoch +stride+)))
         (end (* terminal-epoch +stride+))
         (signature nil) (boundaries nil) (rows nil) (row nil) (event nil) (exhausted nil))
    (rhg.engine:run-world world (* 3 +stride+))
    (setf signature (native-signature world))
    (assert (eql +digest+ (first signature)))
    (rhg.engine:run-world world (1- start))
    (labels ((boundary ()
               (let ((epoch (rhg.engine:world-upkeep-epoch world)))
                 (push (list epoch (equal signature (native-signature world))) boundaries)
                 (case epoch
                   (24 (assert (= (checkpoint-checksum world) 6490699989516639969)))
                   (35 (assert (= (checkpoint-checksum world) 13183739136775532989))))))
             (observe (payer selected anchor contacts)
               (when (equal *identity* (rhg.engine::ref-identity selected))
                 (multiple-value-bind (matter active) (rhg.engine:patch-balances world payer)
                   (let* ((same (equal signature (rhg.engine::current-rule-signature
                                                  world (carrier-at world selected))))
                          (eligible (and same (plusp matter) (>= active 4)))
                          (pair (when eligible
                                  (if exhausted (list :status :unstarted)
                                      (handler-case
                                          (rhg.engine:call-with-work-meter
                                           meter (lambda () (funcall comparison world payer selected anchor contacts authored)))
                                        (rhg.engine:work-exhausted ()
                                          (setf exhausted t)
                                          (list :status :work-exhausted)))))))
                     (setf row (list :attempt (rhg.engine:world-attempt-clock world)
                                     :anchor (rhg.engine::ref-identity anchor) :payer payer
                                     :matter matter :active active :same-signature same :pair pair)))))))
      (boundary)
      (rhg.engine:call-with-lineage
       world
       (lambda ()
         (loop for attempt from start to end
               do (setf row nil event nil)
                  (let ((actual (rhg.engine:step-world world :observe-root-proposal #'observe)))
                    (when row (push (record-native-proposal row actual event) rows)))
                  (when (zerop (mod attempt +stride+)) (boundary))))
       :window 0 :emit (lambda (record) (setf event record))))
    (rhg.engine:validate-world world)
    (list :type type :schema 1 :work-schema rhg.engine:+work-schema+ :seed +seed+
          :identity *identity* :signature signature :authored authored :cap +cap+
          :work (rhg.engine:work-meter-total meter) :exhausted exhausted
          :start-attempt start :terminal-attempt end :terminal-checksum (checkpoint-checksum world)
          :boundaries (nreverse boundaries) :rows (nreverse rows))))

(defun opening-catalog (world)
  (let ((population
          (loop for row across (rhg.engine::entity-table-rows (rhg.engine::world-vertices world))
                when (and row (rhg.engine::vertex-carrier row))
                  collect (let ((ref (rhg.engine::vertex-handle row)))
                            (cons (coerce (rhg.engine:ribbon-bytes world ref) 'list)
                                  (rhg.engine::ref-identity ref)))))
        (catalog rhg.engine::*b1-catalog*))
    (assert (equal (mapcar #'car catalog)
                   '(:s1-flip :s2-bond :s3-break :s4-xfer :s5-encap :s6-release :s7-mutate :s8-splice :s9-retag)))
    (assert (= 36 (length population)))
    (let ((entries
            (loop for (name . bytes) in catalog
                  for encoding = (coerce bytes 'list)
                  for placements = (loop for (physical . identity) in population
                                         when (equal encoding physical) collect identity)
                  do (assert (= 4 (length placements)))
                  collect (list :name name :encoding encoding :placements placements))))
      (assert (= 9 (length (remove-duplicates entries :test #'equal :key (lambda (entry) (getf entry :encoding))))))
      entries)))

(defun collect-edge-matches (world payer actor anchor contacts)
  (let* ((pool (aref (rhg.engine::world-patches world) payer))
         (active (rhg.engine::patch-active pool))
         (spent (rhg.engine::patch-spent pool)))
    (multiple-value-bind (tx status) (rhg.engine:begin-tx world payer :actor actor :anchor anchor)
      (unless tx (return-from collect-edge-matches (values nil status 0)))
      (unwind-protect
           (let ((program (rhg.engine::executable-program world (rhg.engine::vertex-at world actor) nil))
                 (overlay (rhg.engine::active-overlay tx)))
             (if program
                 (rhg.engine::collect-matches world payer program actor anchor contacts
                                              :fuel (rhg.engine::tx-overlay-match-left overlay) :overlay overlay)
                 (values nil :invalid-carrier 0)))
        (rhg.engine:abort-tx tx)
        (setf (rhg.engine::patch-active pool) active
              (rhg.engine::patch-spent pool) spent)))))

(defun match-witness-states (count native-state)
  (let ((states (make-array count :initial-element nil)))
    (loop for state below 256
          unless (= state native-state)
            do (let ((index (rhg.util:rng-below (rhg.util:make-prng state) count)))
                 (unless (aref states index) (setf (aref states index) state))))
    (coerce states 'list)))

(defun preview-match-support (world payer actor anchor contacts replacement)
  (let* ((rng (rhg.engine::world-prng world))
         (native-state (rhg.util:prng-state rng)))
    (flet ((sample-matches ()
             (multiple-value-bind (matches outcome checks) (collect-edge-matches world payer actor anchor contacts)
               (let* ((count (length matches))
                      (native-index (when matches (rhg.util:rng-below (rhg.util:make-prng native-state) count)))
                      (states (if matches (match-witness-states count native-state)
                                  (list (if (zerop native-state) 1 0))))
                      (choices
                        (loop for state in states for index from 0
                              for choice = (list :index (when matches index) :state state)
                              collect (if state
                                          (progn (setf (rhg.util:prng-state rng) state)
                                                 (append choice (preview-edge world payer actor anchor contacts nil)))
                                          (append choice (list :outcome :unwitnessed :partner nil))))))
                 (list :status :compared :match-outcome outcome :checks checks :native-index native-index
                       :matches (mapcar (lambda (regs) (map 'list #'rhg.engine::ref-identity regs)) matches)
                       :choices choices)))))
      (unwind-protect
           (if replacement
               (rhg.probes::call-with-flat-comparison-carrier world *identity* replacement #'sample-matches)
               (sample-matches))
        (setf (rhg.util:prng-state rng) native-state)))))

(defun support-native-choice (cell)
  (nth (or (getf cell :native-index) 0) (getf cell :choices)))

(defun partner-probability (cell partner)
  (let ((choices (getf cell :choices)))
    (when (and choices (notany (lambda (choice) (eq (getf choice :outcome) :unwitnessed)) choices))
      (/ (count partner choices :test #'equal :key (lambda (choice) (getf choice :partner)))
         (length choices)))))

(defun compare-native-support (world payer actor anchor contacts bytes)
  (let ((replacement (rhg.probes::make-flat-comparison-carrier (carrier-at world actor) bytes)))
    (unless replacement (return-from compare-native-support (list :status :baseline-unavailable)))
    (let* ((authored (preview-match-support world payer actor anchor contacts replacement))
           (descendant (preview-match-support world payer actor anchor contacts nil))
           (authored-p (partner-probability authored '(100 1)))
           (descendant-p (partner-probability descendant '(100 1))))
      (list :status (if (and authored-p descendant-p) :compared :incomplete)
            :authored (support-native-choice authored) :descendant (support-native-choice descendant)
            :target-probability (list :authored authored-p :descendant descendant-p)
            :support (list :authored authored :descendant descendant)))))

(defun verify-origin-copy (world target attempt anchor previous-version)
  (rhg.engine:run-world world (1- attempt))
  (let* ((before (coerce (rhg.engine:ribbon-bytes world target) 'list))
         (donor (first (rhg.probes::resolve-path world '((283 1)))))
         (donor-bytes (coerce (rhg.engine:ribbon-bytes world donor) 'list))
         (count (rhg.engine:world-ribbon-event-count world)))
    (assert (and (= previous-version (rhg.engine:ribbon-version world target))
                 (= 3 (rhg.engine:ribbon-version world donor))
                 (= 2 (second donor-bytes))))
    (let* ((outcome (rhg.engine:step-world world))
           (event (car (last (rhg.engine:world-ribbon-events world))))
           (after (coerce (rhg.engine:ribbon-bytes world target) 'list))
           (version (1+ previous-version)))
      (assert (and (eq outcome :commit-ok) (= (1+ count) (rhg.engine:world-ribbon-event-count world))
                   (= version (rhg.engine:ribbon-version world target))
                   (equal after (list* (first before) (second donor-bytes) (rest before)))))
      (assert (equal event (list :attempt attempt :origin :endogenous :operation :copy-slice
                                 :target (append *identity* (list previous-version)) :new-version version
                                 :actor '(290 1 0) :anchor anchor :source '(283 1 3)
                                 :details (list :selector anchor :start 1 :length 1 :after 0) :scope-path nil)))
      (list :event event :outcome outcome :before before :after after :donor-bytes donor-bytes))))

(defun compare-origin-support (world payer actor anchor contacts authored ancestor descendant)
  (let* ((body (carrier-at world actor))
         (live-bytes (coerce (rhg.engine:ribbon-bytes world actor) 'list))
         (base (compare-native-support world payer actor anchor contacts authored)))
    (assert (equal live-bytes descendant))
    (flet ((probe (bytes)
             (let ((replacement (rhg.probes::make-flat-comparison-carrier body bytes)))
               (if replacement (preview-match-support world payer actor anchor contacts replacement)
                   (list :status :baseline-unavailable)))))
      (let* ((sham (probe descendant))
             (parent (probe ancestor))
             (unrestricted (probe (list* (first descendant) 3 3 (cdddr descendant)))))
        (when (eq (getf sham :status) :compared)
          (assert (equal sham (getf (getf base :support) :descendant))))
        (append base (list :interventions (list :sham sham :ancestor parent :unrestricted unrestricted)
                           :intervention-probability (list :sham (partner-probability sham '(100 1))
                                                           :ancestor (partner-probability parent '(100 1))
                                                           :unrestricted (partner-probability unrestricted '(100 1)))))))))

(defun run-edge-origin (world)
  (assert (not (rhg.engine::world-calls-p world)))
  (let* ((fork (rhg.engine::restore-snapshot (rhg.engine::snapshot-world world)))
         (target (first (rhg.probes::resolve-path fork (list *identity*))))
         (first-copy (verify-origin-copy fork target 483 '(163 1) 0))
         (second-copy (verify-origin-copy fork target 45108 '(174 1) 1))
         (ancestor (getf first-copy :after))
         (descendant (getf second-copy :after)))
    (assert (and (equal ancestor (getf second-copy :before)) (equal '(1 2 3) (subseq ancestor 0 3))
                 (equal '(1 2 2 3) (subseq descendant 0 4))))
    (rhg.engine:run-world fork (* 3 +stride+))
    (assert (and (= 2 (rhg.engine:ribbon-version fork target))
                 (equal descendant (coerce (rhg.engine:ribbon-bytes fork target) 'list))
                 (eql +digest+ (first (native-signature fork)))))
    (let ((report
            (run-native-window world :opening-epoch 35 :terminal-epoch 47 :type :e02-edge-origin
                               :comparison (lambda (world payer actor anchor contacts authored)
                                             (assert (equal authored (getf first-copy :before)))
                                             (compare-origin-support world payer actor anchor contacts authored
                                                                     ancestor descendant)))))
      (assert (= (getf report :terminal-checksum) 4293960817138223096))
      (assert (= 17 (count-if (lambda (row) (getf row :pair)) (getf report :rows))))
      (append report (list :copy-history (list first-copy second-copy))))))

(defun run-authored-baseline (world &key match-support)
  (let* ((catalog (opening-catalog world))
         (meter (rhg.engine:make-work-meter +cap+))
         (rows nil) (exhausted nil))
    (assert (not (rhg.engine::world-calls-p world)))
    (assert (member *identity* (getf (second catalog) :placements) :test #'equal))
    (rhg.engine:run-world world (* 3 +stride+))
    (let ((signature (native-signature world)))
      (assert (eql +digest+ (first signature)))
      (labels ((sample (payer actor anchor contacts entry)
                 (let ((result
                         (if exhausted (list :status :unstarted)
                             (handler-case
                                 (rhg.engine:call-with-work-meter
                                  meter
                                  (lambda ()
                                    (let ((replacement (when entry (rhg.probes::make-flat-comparison-carrier
                                                                    (carrier-at world actor) (getf entry :encoding)))))
                                      (cond ((and entry (null replacement)) (list :status :baseline-unavailable))
                                            (match-support (preview-match-support world payer actor anchor contacts replacement))
                                            (t (list* :status :compared
                                                      (preview-edge world payer actor anchor contacts replacement)))))))
                               (rhg.engine:work-exhausted ()
                                 (setf exhausted t)
                                 (list :status :work-exhausted))))))
                   (list* :name (if entry (getf entry :name) :descendant) result))))
        (loop for (attempt anchor-id s2-partner) in *baseline-witnesses*
              do (rhg.engine:run-world world (1- attempt))
                 (let ((checksum (checkpoint-checksum world)) (row nil) (actual nil) (event nil))
                   (rhg.engine:call-with-lineage
                    world
                    (lambda ()
                      (setf actual
                            (rhg.engine:step-world
                             world :observe-root-proposal
                             (lambda (payer actor anchor contacts)
                               (assert (and (= payer +payer+) (equal anchor-id (rhg.engine::ref-identity anchor))
                                            (equal *identity* (rhg.engine::ref-identity actor))
                                            (equal signature (native-signature world))))
                               (multiple-value-bind (matter active) (rhg.engine:patch-balances world payer)
                                 (assert (and (= matter 1) (>= active 4)))
                                 (setf row (list :attempt attempt :opening-checksum checksum
                                                 :anchor anchor-id :payer payer :matter matter :active active
                                                 :matcher (rhg.engine::world-prng-state world) :contacts (length contacts)
                                                 :cells (mapcar (lambda (entry) (sample payer actor anchor contacts entry))
                                                                (if match-support (cons nil catalog) catalog)))))))))
                    :window 0 :emit (lambda (record) (setf event record)))
                   (let* ((partner (native-edge-partner row actual event))
                          (cells (getf row :cells))
                          (s2 (find :s2-bond cells :key (lambda (cell) (getf cell :name))))
                          (s2-choice (if match-support (support-native-choice s2) s2)))
                     (assert (equal '(100 1) partner))
                     (when (and s2-choice (not (eq (getf s2-choice :outcome) :unwitnessed))
                                (eq (getf s2 :status) :compared))
                       (assert (and (eq (getf s2-choice :outcome) :would-commit)
                                    (equal (getf s2-choice :partner) s2-partner))))
                     (when match-support
                       (let ((choice (support-native-choice (first cells))))
                         (when (and choice (not (eq (getf choice :outcome) :unwitnessed)))
                           (assert (and (eq (getf choice :outcome) :would-commit)
                                        (equal (getf choice :partner) partner))))))
                     (push (append row (list :actual actual :native-partner partner)) rows)))))
      (rhg.engine:run-world world (* 35 +stride+))
      (rhg.engine:validate-world world)
      (let ((terminal (checkpoint-checksum world)))
        (assert (= terminal 13183739136775532989))
        (list :type (if match-support :e02-edge-match-support :e02-edge-authored-baseline)
              :schema 1 :work-schema rhg.engine:+work-schema+ :seed +seed+
              :identity *identity* :signature signature :catalog catalog :cap +cap+
              :work (rhg.engine:work-meter-total meter) :exhausted exhausted :rows (nreverse rows)
              :terminal-attempt (* 35 +stride+) :terminal-checksum terminal)))))

(multiple-value-bind (config manifest)
    (rhg.config:read-config (merge-pathnames "configs/E02.sexp" *root*))
  (declare (ignore config))
  (setf (getf manifest :seed) +seed+)
  (with-standard-io-syntax
    (let* ((world (rhg.engine:make-world (rhg.config::parse-config manifest)))
           (arguments (uiop:command-line-arguments))
           (report (cond ((null arguments) (run-follow-ups world))
                         ((equal arguments '("matter"))
                          (let ((diagnosis (run-follow-ups world :cap +matter-cap+ :type :e02-edge-matter
                                                           :follow-up-function #'matter-follow-up)))
                            (assert (= (getf diagnosis :terminal-checksum) 13183739136775532989))
                            diagnosis))
                         ((equal arguments '("native")) (run-native-window world))
                         ((equal arguments '("authored-baseline")) (run-authored-baseline world))
                         ((equal arguments '("match-support")) (run-authored-baseline world :match-support t))
                         ((equal arguments '("forward-window"))
                          (assert (not (rhg.engine::world-calls-p world)))
                          (run-native-window world :opening-epoch 35 :terminal-epoch 47
                                                   :comparison #'compare-native-support :type :e02-edge-forward-window))
                         ((equal arguments '("edge-origin")) (run-edge-origin world))
                         (t (error "Expected no argument, matter, native, authored-baseline, match-support, forward-window, or edge-origin.")))))
      (write report :pretty nil))
    (terpri)))
