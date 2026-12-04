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
(defconstant +funded-floor+ 65)
(defconstant +funded-setup-limit+ 168000)
(defconstant +funded-cell-limit+ 1500)
(defparameter *funded-detection-seeds* '(705 706))
(defparameter *funded-follow-up-seeds* '(707 708))
(defparameter *fixed-anchor-seeds* '(709 710))
(defconstant +endpoint-seed+ 711)
(defparameter *endpoint-anchor* '(38 1))
(defparameter *endpoint-partner* '(39 1))
(defconstant +reversion-seed+ 712)
(defconstant +reversion-edit-attempt+ 814)
(defconstant +authored-comparison-seed+ 713)
(defconstant +contact-comparison-seed+ 714)

(defun shared-probe-budget ()
  (rhg.probes:make-probe-budget (* 4 +paired-cap+)))

(defun collect-panel (source identity &optional preview)
  (let* ((rows nil)
         (budget (shared-probe-budget))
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

(defun fresh-e02-world ()
  (rhg.engine:make-world (rhg.config:read-config (merge-pathnames "configs/E02.sexp" *root*))))

(defun first-native-candidate (measure)
  (let* ((world (fresh-e02-world))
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

(defun collect-funded-panel (world identity seeds budget &optional anchor-roster)
  (let* ((rows nil)
         (result (rhg.probes:run-flat-rule-panel
                  world identity seeds budget +funded-setup-limit+ +funded-cell-limit+
                  (lambda (row) (push row rows)) :preview t :active-floor +funded-floor+
                  :anchor-roster anchor-roster)))
    (append result (list :remaining (rhg.probes:probe-work-remaining budget) :rows (nreverse rows)))))

(defun funded-authored-panel ()
  (let* ((world (rhg.engine:make-flat-world :width 1 :height 1 :reserves '((0 32 40 80))))
         (actor (rhg.engine:install-ribbon world 0 (rhg.engine::token-vector #x41 #x51 #x25)))
         (payer (aref (rhg.engine::world-patches world) 0)))
    (rhg.probes::fixture-edit world nil (lambda (tx) (rhg.engine:tx-new-atom tx 0)))
    (rhg.engine::debit-energy payer (rhg.engine::patch-active payer))
    (collect-funded-panel world (rhg.engine::ref-identity actor) *funded-detection-seeds*
                          (shared-probe-budget))))

(defun root-rule-signature (world identity)
  (let* ((ref (first (rhg.probes::resolve-path world (list identity) :errorp nil)))
         (row (when ref (rhg.engine::vertex-at world ref))))
    (when row (rhg.engine::current-rule-signature world (rhg.engine::vertex-carrier row)))))

(defun follow-candidate-signature (world identity due-epoch)
  (let ((signature (root-rule-signature world identity))
        (stride (* rhg.engine:+fast-epoch-attempts+ rhg.engine::+fast-epochs-per-upkeep+))
        (loss nil))
    (assert signature)
    (loop for epoch from (1+ (rhg.engine:world-upkeep-epoch world)) to due-epoch
          do (rhg.engine:run-world world (* epoch stride))
             (unless (or loss (equal signature (root-rule-signature world identity)))
               (setf loss epoch)))
    (rhg.engine:validate-world world)
    loss))

(defun funded-native-follow-up (world identity &optional fixed-anchors)
  (let* ((budget (shared-probe-budget))
         (first-epoch (rhg.engine:world-upkeep-epoch world))
         (due-epoch (+ first-epoch 20))
         (detection-seeds (if fixed-anchors *fixed-anchor-seeds* *funded-detection-seeds*))
         (follow-up-seeds (if fixed-anchors *fixed-anchor-seeds* *funded-follow-up-seeds*))
         (detection (collect-funded-panel world identity detection-seeds budget (when fixed-anchors :draw)))
         (roster (getf detection :anchor-roster))
         (loss (follow-candidate-signature world identity due-epoch)))
    (list :due-epoch due-epoch :terminal-attempt (rhg.engine:world-attempt-clock world)
          :first-absence loss :detection detection
          :follow-up (cond (loss (list :status :candidate-absent :planned 4 :complete 0 :work 0))
                           ((and fixed-anchors (null roster))
                            (list :status :anchor-roster-unset :planned 4 :complete 0 :work 0))
                           (t (collect-funded-panel world identity follow-up-seeds budget roster)))
          :remaining (rhg.probes:probe-work-remaining budget))))

(defun collect-endpoint-panel (world identity budget)
  (let* ((rows nil)
         (result (rhg.probes:run-flat-rule-panel
                  world identity (list +endpoint-seed+) budget 166000 1000
                  (lambda (row) (push row rows)) :preview t :active-floor +funded-floor+
                  :anchor-roster (list (cons +endpoint-seed+ *endpoint-anchor*))
                  :partner-identity *endpoint-partner*)))
    (append result (list :remaining (rhg.probes:probe-work-remaining budget) :rows (nreverse rows)))))

(defun endpoint-native-follow-up (world identity)
  (unless (and (equal identity '(265 1)) (= 1 (rhg.engine:world-upkeep-epoch world)))
    (error "The native candidate does not match the registered endpoint panel."))
  (let* ((budget (shared-probe-budget))
         (due-epoch 21)
         (detection (collect-endpoint-panel world identity budget))
         (loss (follow-candidate-signature world identity due-epoch)))
    (list :due-epoch due-epoch :terminal-attempt (rhg.engine:world-attempt-clock world)
          :first-absence loss :detection detection
          :follow-up (if loss
                         (list :status :candidate-absent :planned 8 :complete 0 :work 0)
                         (collect-endpoint-panel world identity budget))
          :remaining (rhg.probes:probe-work-remaining budget))))

(defun trace-reversion-edit (identity)
  (let* ((world (fresh-e02-world))
         (ref (first (rhg.probes::resolve-path world (list identity))))
         (authored (coerce (rhg.engine:ribbon-bytes world ref) 'list)))
    (rhg.engine:run-world world (1- +reversion-edit-attempt+))
    (let ((before (rhg.engine:ribbon-bytes world ref))
          (version (rhg.engine:ribbon-version world ref))
          (count (rhg.engine:world-ribbon-event-count world)))
      (rhg.engine:run-world world +reversion-edit-attempt+)
      (let* ((after (rhg.engine:ribbon-bytes world ref))
             (event (car (last (rhg.engine:world-ribbon-events world))))
             (cursor (getf (getf event :details) :cursor)))
        (unless (and (= 16 version) (= 17 (rhg.engine:ribbon-version world ref))
                     (= (1+ count) (rhg.engine:world-ribbon-event-count world))
                     (eq :endogenous (getf event :origin)) (eq :edit-data (getf event :operation))
                     (equal (getf event :target) (append identity (list version)))
                     (eql +reversion-edit-attempt+ (getf event :attempt))
                     (eql 17 (getf event :new-version))
                     (eql 1 (getf (getf event :details) :mode)) (eql 1 cursor)
                     (= (length before) (length after))
                     (loop for predecessor across before for successor across after for index from 0
                           always (= successor (if (= index cursor) (logxor predecessor #x40) predecessor))))
          (error "The registered single-token ancestor could not be verified."))
        (list :event event :authored-bytes authored :ancestral-bytes (coerce before 'list)
              :derived-bytes (coerce after 'list) :reversion (list cursor (aref after cursor)
                                                               (aref before cursor)))))))

(defun select-contact-extras (world identity)
  (let* ((ref (first (rhg.probes::resolve-path world (list identity))))
         (patch (rhg.engine::vertex-patch (rhg.engine::vertex-at world ref))))
    (loop for row across (rhg.engine::entity-table-rows (rhg.engine::world-vertices world))
          for candidate = (when row (rhg.engine::ref-identity (rhg.engine::vertex-handle row)))
          when (and row (= patch (rhg.engine::vertex-patch row))
                    (null (rhg.engine::vertex-carrier row)) (zerop (rhg.engine::vertex-role row))
                    (not (member candidate (list *endpoint-anchor* *endpoint-partner*) :test #'equal)))
            collect candidate into extras
          when (= 2 (length extras)) return extras
          finally (return extras))))

(defun collect-encoding-panel (world identity budget history authored &optional context-extras)
  (let* ((seed (cond (context-extras +contact-comparison-seed+)
                     (authored +authored-comparison-seed+)
                     (t +reversion-seed+)))
         (rows nil)
         (result (rhg.probes:run-flat-rule-panel
                  world identity (list seed) budget 166000 1000
                  (lambda (row) (push row rows)) :preview t :active-floor +funded-floor+
                  :anchor-roster (list (cons seed *endpoint-anchor*))
                  :partner-identity *endpoint-partner*
                  :ribbon-reversion (unless authored (getf history :reversion))
                  :authored-bytes (when authored (getf history :authored-bytes))
                  :context-extras context-extras)))
    (append result (list :remaining (rhg.probes:probe-work-remaining budget) :rows (nreverse rows)))))

(defun encoding-native-follow-up (world identity &optional authored contexts)
  (unless (and (equal identity '(265 1)) (= 1 (rhg.engine:world-upkeep-epoch world)))
    (error "The native candidate does not match the registered encoding panel."))
  (let* ((history (trace-reversion-edit identity))
         (derived (getf history :derived-bytes))
         (ref (first (rhg.probes::resolve-path world (list identity))))
         (budget (shared-probe-budget))
         (extras (when contexts (select-contact-extras world identity)))
         (planned (if contexts 8 4)))
    (unless (equal derived (coerce (rhg.engine:ribbon-bytes world ref) 'list))
      (error "The detection encoding differs from the verified descendant."))
    (when (and contexts (/= 2 (length extras)))
      (return-from encoding-native-follow-up (list :status :extra-roster-unavailable :planned 16 :complete 0)))
    (let* ((detection (collect-encoding-panel world identity budget history authored extras))
           (loss (follow-candidate-signature world identity 21)))
      (list :history history :due-epoch 21 :terminal-attempt (rhg.engine:world-attempt-clock world)
            :first-absence loss :detection detection
            :follow-up (cond (loss (list :status :candidate-absent :planned planned :complete 0 :work 0))
                             ((not (equal derived (coerce (rhg.engine:ribbon-bytes world ref) 'list)))
                              (list :status :encoding-changed :planned planned :complete 0 :work 0))
                             (t (collect-encoding-panel world identity budget history authored extras)))
            :remaining (rhg.probes:probe-work-remaining budget)))))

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
                 ((equal arguments '("funded"))
                  (list :schema 1 :work-schema rhg.engine:+work-schema+ :cap +paired-cap+
                        :method :funded-preview :active-floor +funded-floor+
                        :detection-seeds *funded-detection-seeds* :follow-up-seeds *funded-follow-up-seeds*
                        :authored (funded-authored-panel)
                        :native (first-native-candidate #'funded-native-follow-up)))
                 ((equal arguments '("fixed-anchors"))
                  (list :schema 1 :work-schema rhg.engine:+work-schema+ :cap +paired-cap+
                        :method :funded-fixed-anchors :active-floor +funded-floor+
                        :seeds *fixed-anchor-seeds*
                        :native (first-native-candidate
                                 (lambda (world identity) (funded-native-follow-up world identity t)))))
                 ((equal arguments '("endpoint-bits"))
                  (list :schema 1 :work-schema rhg.engine:+work-schema+ :cap +paired-cap+
                        :method :funded-endpoint-bits :active-floor +funded-floor+
                        :seed +endpoint-seed+ :anchor *endpoint-anchor* :partner *endpoint-partner*
                        :native (first-native-candidate #'endpoint-native-follow-up)))
                 ((equal arguments '("ancestral"))
                  (list :schema 1 :work-schema rhg.engine:+work-schema+ :cap +paired-cap+
                        :method :funded-ancestral-reversion :active-floor +funded-floor+
                        :seed +reversion-seed+ :anchor *endpoint-anchor* :partner *endpoint-partner*
                        :native (first-native-candidate #'encoding-native-follow-up)))
                 ((equal arguments '("authored"))
                  (list :schema 1 :work-schema rhg.engine:+work-schema+ :cap +paired-cap+
                        :method :funded-authored-comparison :active-floor +funded-floor+
                        :seed +authored-comparison-seed+ :anchor *endpoint-anchor* :partner *endpoint-partner*
                        :native (first-native-candidate
                                 (lambda (world identity) (encoding-native-follow-up world identity t)))))
                 ((equal arguments '("contact-context"))
                  (list :schema 1 :work-schema rhg.engine:+work-schema+ :cap +paired-cap+
                        :method :funded-contact-context :active-floor +funded-floor+
                        :seed +contact-comparison-seed+ :anchor *endpoint-anchor* :partner *endpoint-partner*
                        :native (first-native-candidate
                                 (lambda (world identity) (encoding-native-follow-up world identity t t)))))
                 (t (error "Expected no arguments, profile, preview, funded, fixed-anchors, endpoint-bits, ancestral, authored, or contact-context.")))
           :pretty nil))
  (terpri))
