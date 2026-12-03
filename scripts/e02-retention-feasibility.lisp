(require :asdf)

(defparameter *root*
  (uiop:pathname-parent-directory-pathname (uiop:pathname-directory-pathname *load-truename*)))
(let ((*standard-output* *error-output*))
  (asdf:load-asd (merge-pathnames "rhg.asd" *root*))
  (asdf:load-system "rhg/engine"))

(defconstant +detection-epoch+ 4)
(defconstant +follow-up-epochs+ 20)
(defconstant +upkeep-stride+
  (* rhg.engine:+fast-epoch-attempts+ rhg.engine::+fast-epochs-per-upkeep+))

(defun make-arm (template seed editable)
  (let ((manifest (copy-list template)))
    (setf (getf manifest :seed) seed
          (getf manifest :editable-ribbons) editable
          (getf manifest :max-attempts) (* (+ +detection-epoch+ +follow-up-epochs+) +upkeep-stride+))
    (values (rhg.engine:make-world (rhg.config::parse-config manifest)) manifest)))

(defun matched-initial-images-p (editable frozen)
  (let ((left (rhg.engine::snapshot-world editable))
        (right (rhg.engine::snapshot-world frozen)))
    ;; Normalize the editable-ribbons flag in the checkpoint feature block.
    (setf (second (car (last left))) nil)
    (equal left right)))

(defun rule-instance (rule)
  (list (getf rule :scope-path) (subseq (getf rule :record) 0 2) (getf rule :signature)))

(defun measure-arm (world manifest)
  (assert (and (rhg.engine:world-upkeep-enabled-p world)
               (not (rhg.engine:world-hierarchy-p world))
               (not (rhg.engine:world-interfaces-p world))))
  (let* ((baseline (rhg.engine:capture-rule-population world))
         (initial-instances (mapcar #'rule-instance baseline))
         (signatures (make-hash-table :test #'equal))
         (meter (rhg.engine:make-work-meter))
         (detections nil)
         (boundaries nil))
    (dolist (rule baseline) (setf (gethash (getf rule :signature) signatures) t))
    (loop for epoch from 1 to (+ +detection-epoch+ +follow-up-epochs+)
          do (rhg.engine:call-with-work-meter
              meter (lambda () (rhg.engine:run-world world (* epoch +upkeep-stride+))))
             (rhg.engine:validate-world world)
             (let* ((population (rhg.engine:capture-rule-population world))
                    (instances (mapcar #'rule-instance population))
                    (edits (rhg.engine:world-ribbon-origin-count world :endogenous)))
               (unless (getf manifest :editable-ribbons)
                 (assert (zerop edits))
                 (assert (subsetp instances initial-instances :test #'equal)))
               (when (<= epoch +detection-epoch+)
                 (dolist (rule population)
                   (let ((signature (getf rule :signature)))
                     (unless (gethash signature signatures)
                       (setf (gethash signature signatures) t)
                       (push (list :epoch epoch :due-epoch (+ epoch +follow-up-epochs+)
                                   :instance (rule-instance rule) :status :awaiting :first-absence nil
                                   :assay :no-compatible-relay-interface)
                             detections)))))
               (dolist (candidate detections)
                 (when (and (eq :awaiting (getf candidate :status))
                            (not (member (getf candidate :instance) instances :test #'equal)))
                   (setf (getf candidate :status) :absent (getf candidate :first-absence) epoch))
                 (when (and (eq :awaiting (getf candidate :status)) (= epoch (getf candidate :due-epoch)))
                   (setf (getf candidate :status) :present-through-due)))
               (push (list :epoch epoch :attempt (rhg.engine:world-attempt-clock world)
                           :work (rhg.engine:work-meter-total meter) :executable (length population)
                           :edits edits :checksum (rhg.engine::snapshot-checksum
                                                  (rhg.engine::snapshot-world world)))
                     boundaries)))
    (list :manifest manifest :boundaries (nreverse boundaries) :detections (nreverse detections)
          :production-work (rhg.engine:work-meter-total meter)
          :relay-eligible 0 :assays-run 0)))

(defun measure-pair (template seed)
  (multiple-value-bind (editable editable-manifest) (make-arm template seed t)
    (multiple-value-bind (frozen frozen-manifest) (make-arm template seed nil)
      (assert (matched-initial-images-p editable frozen))
      (let ((left (measure-arm editable editable-manifest))
            (right (measure-arm frozen frozen-manifest)))
        (list :seed seed :editable left :frozen right
              :equal-probe-cap (floor (min (getf left :production-work) (getf right :production-work)) 4))))))

(multiple-value-bind (config template) (rhg.config:read-config (merge-pathnames "configs/E02.sexp" *root*))
  (declare (ignore config))
  (with-standard-io-syntax
    (write (list :schema 1 :work-schema rhg.engine:+work-schema+
                 :detection-through +detection-epoch+ :follow-up-epochs +follow-up-epochs+
                 :pairs (loop for seed in '(101 102) collect (measure-pair template seed)))
           :pretty nil)
    (terpri)))
