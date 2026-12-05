(require :asdf)

(let* ((directory (uiop:pathname-directory-pathname *load-truename*))
       (root (uiop:pathname-parent-directory-pathname directory))
       (*standard-output* *error-output*))
  (asdf:load-asd (merge-pathnames "rhg.asd" root))
  (asdf:load-system "rhg/probes"))

(defconstant +terminal+ 65536)
(defconstant +sample-stride+ 8)
(defconstant +cap+ 347170)

(defun opening-callers (world)
  (loop for row across (rhg.engine::entity-table-rows (rhg.engine::world-vertices world))
        for ref = (when (and row (rhg.engine::vertex-carrier row)) (rhg.engine::vertex-handle row))
        when (and ref (equalp rhg.engine::*composition-caller* (rhg.engine:ribbon-bytes world ref))) collect ref))

(defun collect-effects (event)
  (when event
    (rhg.engine::charge-work :readouts (+ 1 (length (getf event :vertex-effects)) (length (getf event :edge-effects))))
    (rhg.probes::flat-root-change event)))

(defun preview-composition (world payer actor anchor contacts replacement)
  (multiple-value-bind (outcome event matcher)
      (rhg.probes::preview-flat-comparison world payer actor anchor contacts replacement)
    (list :outcome outcome :matcher-final matcher :effects (collect-effects event))))

(defun compare-composition (world payer actor anchor contacts)
  (let* ((row (rhg.engine::vertex-at world actor))
         (body (rhg.engine::vertex-carrier row))
         (expanded (rhg.probes::make-flat-comparison-carrier body rhg.engine::*composition-expanded*)))
    (if expanded
        (list :status :compared :calls (preview-composition world payer actor anchor contacts nil)
              :expanded (preview-composition world payer actor anchor contacts expanded))
        (list :status :baseline-unavailable))))

(defun record-comparison (world sample actual event)
  (when (eq :compared (getf sample :status))
    (let* ((profile (getf sample :calls)) (outcome (getf profile :outcome)))
      (assert (eq actual (if (eq outcome :would-commit) :commit-ok outcome)))
      (assert (= (getf profile :matcher-final) (rhg.engine::world-prng-state world)))
      (assert (equal (getf profile :effects) (collect-effects event)))))
  (append sample (list :native actual
                       :callee-uses (remove-if-not (lambda (use) (eq :call (getf use :kind)))
                                                   (getf event :rule-uses)))))

(defun run-seed (seed)
  (let* ((world (rhg.engine::make-e03-smoke-world seed))
         (callers (opening-callers world))
         (meter (rhg.engine:make-work-meter +cap+))
         (exhausted nil) (proposals 0) (off-encoding 0) (unfunded 0) (funded 0)
         (rows nil) (sample nil) (event nil))
    (assert (= 4 (length callers)))
    (assert (= (length rhg.engine::*composition-caller*) (length rhg.engine::*composition-expanded*)))
    (labels ((preview-pair (payer actor anchor contacts)
               (if exhausted (list :status :unstarted)
                   (handler-case
                       (rhg.engine:call-with-work-meter
                        meter (lambda () (compare-composition world payer actor anchor contacts)))
                     (rhg.engine:work-exhausted ()
                       (setf exhausted t)
                       (list :status :work-exhausted)))))
             (observe (payer actor anchor contacts)
               (when (member actor callers)
                 (incf proposals)
                 (let ((active (nth-value 1 (rhg.engine:patch-balances world payer))))
                   (cond ((not (equalp rhg.engine::*composition-caller* (rhg.engine:ribbon-bytes world actor)))
                          (incf off-encoding))
                         ((zerop active) (incf unfunded))
                         (t (let ((rank (incf funded)))
                              (when (zerop (mod (1- rank) +sample-stride+))
                                (setf sample (list* :rank rank :attempt (rhg.engine:world-attempt-clock world)
                                                    :actor (rhg.engine::ref-identity actor) :anchor (rhg.engine::ref-identity anchor)
                                                    :payer payer :active active :matcher (rhg.engine::world-prng-state world)
                                                    (preview-pair payer actor anchor contacts)))))))))))
      (rhg.engine:call-with-lineage
       world
       (lambda ()
         (loop for attempt from 1 to +terminal+
               do (setf sample nil event nil)
                  (let ((actual (rhg.engine:step-world world :observe-root-proposal #'observe)))
                    (when sample (push (record-comparison world sample actual event) rows)))
                  (when (zerop (mod attempt 16384)) (rhg.engine:validate-world world))))
       :rule-uses t :window 0 :emit (lambda (record) (setf event record))))
    (assert (= proposals (+ off-encoding unfunded funded)))
    (list :seed seed :callers (mapcar #'rhg.engine::ref-identity callers)
          :proposals proposals :off-encoding off-encoding :unfunded unfunded :funded funded
          :comparison-work (rhg.engine:work-meter-total meter) :exhausted exhausted :rows (nreverse rows)
          :outcomes (rhg.engine:world-outcomes world) :call-metrics (rhg.engine:world-call-metrics world)
          :inventory (multiple-value-list (rhg.engine:physical-inventory world))
          :terminal-checksum (rhg.engine::snapshot-checksum (rhg.engine::snapshot-world world)))))

(with-standard-io-syntax
  (write (list :type :e03-native-expansion :schema 1 :work-schema rhg.engine:+work-schema+
               :terminal-attempt +terminal+ :sample-stride +sample-stride+ :cap +cap+
               :arms (mapcar #'run-seed '(101 102 103 104))) :pretty nil)
  (terpri))
