(require :asdf)

(defparameter *root*
  (uiop:pathname-parent-directory-pathname (uiop:pathname-directory-pathname *load-truename*)))
(let ((*standard-output* *error-output*))
  (asdf:load-asd (merge-pathnames "rhg.asd" *root*))
  (asdf:load-system "rhg/probes"))

(defconstant +stride+ (* rhg.engine:+fast-epoch-attempts+ rhg.engine::+fast-epochs-per-upkeep+))
(defconstant +sample-stride+ 8)

;; Entries are detection epoch, root slot and generation, and signature digest.
(defparameter *cohorts*
  '((101 348653 ((1 (265 1) 7674052092194179585)
                 (1 (266 1) 5463857596204636012)
                 (1 (272 1) 7252705060542243241)
                 (1 (274 1) 17340368211851053895)))
    (102 347170 ((1 (284 1) 5251864863836247084)
                 (3 (284 1) 10397578543440268790)))))

(defstruct candidate
  epoch identity digest signature authored opening first-absence
  (proposals 0) (off-signature 0) (unfunded 0) (funded 0) rows)

(defun root-ref (world identity)
  (first (rhg.probes::resolve-path world (list identity) :errorp nil)))

(defun candidate-report (candidate)
  (list :epoch (candidate-epoch candidate) :identity (candidate-identity candidate)
        :signature (candidate-signature candidate) :authored (candidate-authored candidate)
        :opening (candidate-opening candidate) :first-absence (candidate-first-absence candidate)
        :proposals (candidate-proposals candidate) :off-signature (candidate-off-signature candidate)
        :unfunded (candidate-unfunded candidate) :funded (candidate-funded candidate)
        :rows (reverse (candidate-rows candidate))))

(defun compare-proposal (world payer actor anchor contacts candidate)
  (let* ((body (rhg.engine::vertex-carrier (rhg.engine::vertex-at world actor)))
         (replacement (rhg.probes::make-flat-comparison-carrier body (candidate-authored candidate))))
    (unless replacement
      (return-from compare-proposal (list :status :baseline-unavailable)))
    (multiple-value-bind (authored authored-event)
        (rhg.probes::preview-flat-comparison world payer actor anchor contacts replacement)
      (multiple-value-bind (descendant descendant-event)
          (rhg.probes::preview-flat-comparison world payer actor anchor contacts nil)
        (rhg.engine::charge-work
         :readouts (+ 1 (length (getf authored-event :vertex-effects)) (length (getf authored-event :edge-effects))
                      (length (getf descendant-event :vertex-effects)) (length (getf descendant-event :edge-effects))))
        (let ((authored-root (rhg.probes::flat-root-change authored-event))
              (descendant-root (rhg.probes::flat-root-change descendant-event)))
          (list :status :compared :authored-outcome authored :descendant-outcome descendant
                :authored-root authored-root :descendant-root descendant-root
                :authored-syntax (length (getf authored-event :structural-ancestry))
                :descendant-syntax (length (getf descendant-event :structural-ancestry))))))))

(defun run-cohort (template seed cap registrations)
  (let* ((manifest (copy-list template))
         (world (progn (setf (getf manifest :seed) seed)
                       (rhg.engine:make-world (rhg.config::parse-config manifest))))
         (meter (rhg.engine:make-work-meter cap))
         (exhausted nil)
         (candidates
           (loop for (epoch identity digest) in registrations
                 for ref = (root-ref world identity)
                 for bytes = (when ref (rhg.engine:ribbon-bytes world ref))
                 do (assert bytes)
                 collect (make-candidate :epoch epoch :identity identity :digest digest
                                         :authored (coerce bytes 'list))))
         (sample nil))
    (labels ((boundary (epoch)
               (let ((rules (rhg.engine:capture-rule-population world)))
                 (dolist (candidate candidates)
                   (let* ((entry (find (candidate-identity candidate) rules :test #'equal
                                       :key (lambda (rule) (subseq (getf rule :record) 0 2))))
                          (signature (getf entry :signature)))
                     (cond ((= epoch (candidate-epoch candidate))
                            (assert (eql (candidate-digest candidate) (first signature)))
                            (setf (candidate-signature candidate) signature
                                  (candidate-opening candidate) (getf entry :record)))
                           ((and (candidate-signature candidate) (null (candidate-first-absence candidate))
                                 (<= epoch (+ 20 (candidate-epoch candidate)))
                                 (not (equal signature (candidate-signature candidate))))
                            (setf (candidate-first-absence candidate) epoch)))))))
             (observe (payer actor anchor contacts)
               (let* ((attempt (rhg.engine:world-attempt-clock world))
                      (identity (rhg.engine::ref-identity actor))
                      (candidate
                        (find-if (lambda (entry)
                                   (and (candidate-signature entry) (not (candidate-first-absence entry))
                                        (<= attempt (* +stride+ (+ 20 (candidate-epoch entry))))
                                        (equal identity (candidate-identity entry))))
                                 candidates)))
                 (when candidate
                   (incf (candidate-proposals candidate))
                   (let* ((carrier (rhg.engine::vertex-carrier (rhg.engine::vertex-at world actor)))
                          (signature (rhg.engine::current-rule-signature world carrier))
                          (active (nth-value 1 (rhg.engine:patch-balances world payer))))
                     (cond ((not (equal signature (candidate-signature candidate)))
                            (incf (candidate-off-signature candidate)))
                           ((zerop active) (incf (candidate-unfunded candidate)))
                           (t
                            (let ((rank (incf (candidate-funded candidate))))
                              (when (zerop (mod (1- rank) +sample-stride+))
                                (setf sample
                                      (cons candidate
                                            (append (list :rank rank :attempt attempt :anchor (rhg.engine::ref-identity anchor)
                                                          :payer payer :active active)
                                                    (if exhausted (list :status :unstarted)
                                                        (handler-case
                                                            (rhg.engine:call-with-work-meter
                                                             meter
                                                             (lambda () (compare-proposal world payer actor anchor
                                                                                           contacts candidate)))
                                                          (rhg.engine:work-exhausted ()
                                                            (setf exhausted t)
                                                            (list :status :exhausted))))))))))))))))
      (loop for epoch from 1 to 24
            do (loop while (< (rhg.engine:world-attempt-clock world) (* epoch +stride+))
                     do (setf sample nil)
                        (let ((actual (rhg.engine:step-world world :observe-root-proposal #'observe)))
                          (when sample
                            (let ((predicted (getf (cdr sample) :descendant-outcome)))
                              (when predicted
                                (assert (eq actual (if (eq predicted :would-commit) :commit-ok predicted)))))
                            (push (append (cdr sample) (list :actual actual))
                                  (candidate-rows (car sample))))))
               (boundary epoch)))
    (rhg.engine:validate-world world)
    (list :seed seed :cap cap :sample-stride +sample-stride+ :exhausted exhausted
          :work (rhg.engine:work-meter-total meter) :candidates (mapcar #'candidate-report candidates)
          :terminal-checksum (rhg.engine::snapshot-checksum (rhg.engine::snapshot-world world)))))

(multiple-value-bind (config template)
    (rhg.config:read-config (merge-pathnames "configs/E02.sexp" *root*))
  (declare (ignore config))
  (with-standard-io-syntax
    (write (list :type :e02-cohort-exposure :schema 1 :work-schema rhg.engine:+work-schema+
                 :arms (loop for (seed cap roster) in *cohorts* collect (run-cohort template seed cap roster)))
           :pretty nil)
    (terpri)))
