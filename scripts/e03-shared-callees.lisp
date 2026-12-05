(require :asdf)

(let* ((directory (uiop:pathname-directory-pathname *load-truename*))
       (root (uiop:pathname-parent-directory-pathname directory))
       (*standard-output* *error-output*))
  (asdf:load-asd (merge-pathnames "rhg.asd" root))
  (asdf:load-system "rhg/probes"))

(defparameter *shared-pattern*
  (rhg.engine::token-vector #x01 #x05 #x05 #x04
                            #x46 #x24 #x2C #x26 #x2C #x28 #x2C
                            #x46 #x24 #x2D #x27 #x2C #x28 #x2D #x4C #x25))

(defparameter *inputs*
  (loop for order in '(:forward :reverse)
        append (loop for bit in '(0 1)
                     append (loop for caller in '(:a :b) collect (list caller bit order)))))

(defstruct reuse-fixture world callers helpers anchors contacts construction)

(defun caller-bytes (arm name)
  (let ((sequence
          (ecase arm
            (:shared (concatenate '(vector rhg.util:u8) *shared-pattern* (rhg.engine::token-vector #x21 #x26 #x25 #x21 #x27 #x25)))
            (:dedicated rhg.engine::*composition-caller*)
            (:expanded (rhg.engine::token-vector #x41 #x4C #x25 #x51 #x25 #x10 #x25 #x12 #x25)))))
    (if (eq name :a) sequence
        (concatenate '(vector rhg.util:u8) sequence (rhg.engine::token-vector #x10 #x25)))))

(defun fixture-primitive (world bit)
  (let ((anchor nil))
    (assert (eq :commit-ok
                (rhg.engine:transact world 0
                  (lambda (tx)
                    (multiple-value-bind (outcome ref) (rhg.engine:tx-new-atom tx bit)
                      (setf anchor ref)
                      outcome)))))
    anchor))

(defun install-helpers (world)
  (list (rhg.engine:install-ribbon world 0 rhg.engine::*composition-set*)
        (rhg.engine:install-ribbon world 0 rhg.engine::*composition-flip-retag*)))

(defun wire-callers (world callers helpers shared)
  (assert (eq :commit-ok
              (rhg.engine:transact world 0
                (lambda (tx)
                  (flet ((wire (ends) (assert (eq :staged (apply #'rhg.engine:tx-add-edge tx ends)))))
                    (if shared
                        (loop for callee in (first helpers) for port from 0
                              do (wire (append (mapcar (lambda (caller) (list caller port)) callers)
                                               (list (list callee 0)))))
                        (loop for caller in callers for pair in helpers
                              do (loop for callee in pair for port from 0
                                       do (wire (list (list caller port) (list callee 0))))))))))))

(defun build-reuse-fixture (arm)
  (let* ((world (rhg.engine:make-flat-world :width 1 :height 1 :seed 501 :upkeep nil :editable-ribbons nil
                                            :calls (not (eq arm :expanded)) :reserves '((0 512 384 0))))
         (opening (multiple-value-list (rhg.engine:patch-balances world 0)))
         (anchors (loop for (nil bit) in *inputs* collect (fixture-primitive world bit)))
         (callers (loop for name in '(:a :b) collect (rhg.engine:install-ribbon world 0 (caller-bytes arm name))))
         (helpers (ecase arm
                    (:shared (let ((pair (install-helpers world))) (list pair pair)))
                    (:dedicated (list (install-helpers world) (install-helpers world)))
                    (:expanded '(nil nil)))))
    (unless (eq arm :expanded) (wire-callers world callers helpers (eq arm :shared)))
    (rhg.engine:validate-world world)
    (let* ((closing (multiple-value-list (rhg.engine:patch-balances world 0)))
           (inventory (multiple-value-list (rhg.engine:physical-inventory world)))
           (contacts (loop for row across (rhg.engine::entity-table-rows (rhg.engine::world-vertices world))
                           when row collect (rhg.engine::vertex-handle row))))
      (assert (= (- (first opening) (first closing)) (reduce #'+ inventory)))
      (make-reuse-fixture :world world :callers callers :helpers helpers :anchors anchors :contacts contacts
                          :construction (list :inventory inventory :matter (reduce #'+ inventory)
                                              :energy (- (second opening) (second closing))
                                              :caller-tokens (mapcar (lambda (ref) (length (rhg.engine:ribbon-bytes world ref))) callers))))))

(defun atom-bit-role (world ref)
  (let ((row (rhg.engine::vertex-at world ref)))
    (list (rhg.engine::vertex-state row) (rhg.engine::vertex-role row))))

(defun reuse-attempt (fixture index)
  (destructuring-bind (name bit order) (nth index *inputs*)
    (let* ((world (reuse-fixture-world fixture))
           (actor (nth (if (eq name :a) 0 1) (reuse-fixture-callers fixture)))
           (anchor (nth index (reuse-fixture-anchors fixture)))
           (contacts (if (eq order :forward) (reuse-fixture-contacts fixture) (reverse (reuse-fixture-contacts fixture))))
           (opening (multiple-value-list (rhg.engine:patch-balances world 0)))
           (meter (rhg.engine:make-work-meter))
           (outcome nil) (event nil))
      (assert (equal (list bit 0) (atom-bit-role world anchor)))
      (rhg.engine:call-with-work-meter
       meter (lambda () (rhg.engine:call-with-lineage
                         world (lambda () (setf outcome (rhg.engine::ribbon-attempt world 0 actor anchor contacts)))
                         :rule-uses t :window 0 :emit (lambda (record) (setf event record)))))
      (rhg.engine:validate-world world)
      (let ((closing (multiple-value-list (rhg.engine:patch-balances world 0))))
        (assert (= (first opening) (first closing)))
        (list :input (list name bit order) :outcome outcome :result (atom-bit-role world anchor)
              :actor (rhg.engine::ref-identity actor) :anchor (rhg.engine::ref-identity anchor)
              :calls (loop for use in (getf event :rule-uses) when (eq :call (getf use :kind)) collect (getf use :record))
              :energy (- (second opening) (second closing)) :matcher-final (rhg.engine::world-prng-state world)
              :work (rhg.engine:work-meter-total meter))))))

(defun run-reuse-arm (arm)
  (let* ((fixture (build-reuse-fixture arm))
         (world (reuse-fixture-world fixture))
         (rows (loop for index below (length *inputs*) collect (reuse-attempt fixture index))))
    (list :arm arm :construction (reuse-fixture-construction fixture) :rows rows
          :terminal-checksum (rhg.engine::snapshot-checksum (rhg.engine::snapshot-world world)))))

(defun run-tail-control (suppress)
  (let* ((fixture (build-reuse-fixture :shared))
         (world (reuse-fixture-world fixture))
         (callee (second (first (reuse-fixture-helpers fixture))))
         (body (rhg.engine::vertex-carrier (rhg.engine::vertex-at world callee)))
         (bytes (copy-seq rhg.engine::*composition-flip-retag*)))
    (when suppress (fill bytes #x62 :start 3))
    (rhg.probes::call-with-flat-comparison-carrier
     world (rhg.engine::ref-identity callee) (rhg.probes::make-flat-comparison-carrier body bytes)
     (lambda () (list (reuse-attempt fixture 0) (reuse-attempt fixture 1))))))

(defun reuse-checks (arms sham suppressed)
  (let* ((shared (getf (first arms) :rows))
         (helper-records (getf (first shared) :calls)))
    (list :equivalent-outputs
          (every (lambda (arm)
                   (every (lambda (row)
                            (and (eq :commit-ok (getf row :outcome))
                                 (equal (getf row :result) (list (if (eq :a (first (getf row :input))) 0 1) 1))))
                          (getf arm :rows))) arms)
          :same-physical-helpers (and (= 2 (length helper-records))
                                      (every (lambda (row) (equal helper-records (getf row :calls))) shared))
          :matched-sham (equal sham (subseq shared 0 2))
          :both-outputs-depend-on-tail
          (and (every (lambda (row) (and (eq :commit-ok (getf row :outcome)) (equal helper-records (getf row :calls)))) suppressed)
               (equal '((1 0) (0 0)) (mapcar (lambda (row) (getf row :result)) suppressed))))))

(let* ((arms (mapcar #'run-reuse-arm '(:shared :dedicated :expanded)))
       (sham (run-tail-control nil))
       (suppressed (run-tail-control t))
       (checks (reuse-checks arms sham suppressed)))
  (with-standard-io-syntax
    (write (list :type :e03-shared-callees :schema 1 :work-schema rhg.engine:+work-schema+
                 :arms arms :sham sham :tail-suppressed suppressed :checks checks) :pretty nil)
    (terpri))
  (unless (loop for (nil passed) on checks by #'cddr always passed) (uiop:quit 1)))
