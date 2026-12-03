(in-package #:rhg.probes)

(defun flat-rule-effects (event)
  (let ((created 0) (deleted 0) (state 0) (role 0) (moved 0)
        (added 0) (removed 0) (rewired 0))
    (dolist (edit (getf event :vertex-effects))
      (let ((before (getf edit :before)) (after (getf edit :after)))
        (cond ((null before) (when after (incf created)))
              ((null after) (incf deleted))
              (t (unless (eql (getf before :state) (getf after :state)) (incf state))
                 (unless (eql (getf before :role) (getf after :role)) (incf role))
                 (unless (eql (getf before :patch) (getf after :patch)) (incf moved))))))
    (dolist (edit (getf event :edge-effects))
      (let ((before (getf edit :before)) (after (getf edit :after)))
        (cond ((null before) (when after (incf added)))
              ((null after) (incf removed))
              ((not (equal before after)) (incf rewired)))))
    (list :vertices-created created :vertices-deleted deleted :state-changes state
          :role-changes role :moves moved :edges-added added :edges-removed removed :rewires rewired)))

(defun flat-rule-cell (image identity seed arm)
  (let* ((fork (rhg.engine::restore-snapshot (rhg.engine::copy-checkpoint-state image)))
         (actor (first (resolve-path fork (list identity))))
         (row (rhg.engine::vertex-at fork actor))
         (payer (rhg.engine::vertex-patch row))
         (carrier (rhg.engine::vertex-carrier row))
         (head (rhg.engine::ribbon-head carrier 0))
         (rows (rhg.engine::entity-table-rows
                (rhg.engine::scope-vertices (rhg.engine::carrier-scope carrier))))
         (contacts (aref (rhg.engine::schedule-candidates (rhg.engine::ensure-schedule fork)) payer))
         (eligible
           (loop for ref in contacts for local = (rhg.engine::vertex-at fork ref)
                 when (and (= (rhg.engine::vertex-patch local) payer)
                           (null (rhg.engine::vertex-carrier local)))
                   collect ref))
         (event nil))
    (rhg.engine::charge-work :readouts (length contacts))
    (unless eligible
      (return-from flat-rule-cell (list :status :no-primitive-anchor)))
    (let* ((draw (rhg.util:make-prng (rhg.util:derive-seed seed #x414E43484F52)))
           (anchor (nth (rhg.util:rng-below draw (length eligible)) eligible))
           (before (rhg.engine::vertex-at fork anchor))
           (index (rhg.engine:handle-id head))
           (byte (rhg.engine::token-byte (aref rows index)))
           (outcome nil))
      (rhg.engine::charge-work :edits)
      (setf (aref rows index) (rhg.engine::token-vertex head (if (eq arm :sham) byte 0))
            (rhg.util:prng-state (rhg.engine::world-prng fork)) (rhg.util:derive-seed seed #x4D41544348))
      (rhg.engine:call-with-lineage fork
       (lambda () (setf outcome (rhg.engine::ribbon-attempt fork payer actor anchor contacts)))
       :window 0 :emit (lambda (record) (setf event record)))
      (rhg.engine:validate-world fork)
      (rhg.engine::charge-work :readouts (+ 1 (length (getf event :vertex-effects))
                                              (length (getf event :edge-effects))))
      (list :status :complete :anchor (rhg.engine::ref-identity anchor)
            :input (list (rhg.engine::vertex-state before) (rhg.engine::vertex-role before))
            :outcome outcome :effects (flat-rule-effects event)
            :syntax-edits (length (getf event :structural-ancestry))))))

(defun run-flat-rule-panel (source identity seeds budget setup-limit cell-limit emit)
  "Reserve and run paired one-attempt probes on clones of a strict flat world."
  (validate-probe-seeds seeds)
  (check-type setup-limit (integer 1))
  (check-type cell-limit (integer 1))
  (unless (and (eq :strict (rhg.engine:world-decoder-mode source))
               (not (rhg.engine:world-hierarchy-p source))
               (not (rhg.engine:world-interfaces-p source))
               (not (rhg.engine:world-calls-p source)))
    (error "The flat-rule panel requires a strict flat world without interfaces or calls."))
  (let* ((planned (* 2 (length seeds)))
         (reserved (+ setup-limit (* planned cell-limit)))
         (used 0) (complete 0)
         (image nil) (opening nil))
    (multiple-value-bind (admitted available) (reserve-panel-work budget reserved)
      (unless admitted
        (return-from run-flat-rule-panel
          (list :status :unaffordable :planned planned :complete 0 :work 0
                :reservation reserved :available available)))
      (unwind-protect
           (labels ((metered (limit run)
                      (let ((meter (rhg.engine:make-work-meter limit)))
                        (unwind-protect
                             (handler-case (rhg.engine:call-with-work-meter meter run)
                               (rhg.engine:work-exhausted () (list :status :exhausted)))
                          (incf used (rhg.engine:work-meter-total meter))))))
             (let ((setup
                     (metered setup-limit
                       (lambda ()
                         (let* ((actor (first (resolve-path source (list identity) :errorp nil)))
                                (row (when actor (rhg.engine::vertex-at source actor)))
                                (signature (when row (rhg.engine::current-rule-signature
                                                        source (rhg.engine::vertex-carrier row)))))
                           (unless signature
                             (return-from run-flat-rule-panel
                               (list :status :ineligible :planned planned :complete 0
                                     :work (rhg.engine:work-meter-total rhg.engine::*work-meter*)
                                     :reservation reserved :available available)))
                           (rhg.engine::charge-work :readouts (length signature))
                           (setf image (rhg.engine::snapshot-world source)
                                 opening (list :checksum (rhg.engine::snapshot-checksum image)
                                               :attempt (rhg.engine:world-attempt-clock source)
                                               :actor (rhg.engine::carrier-identity row) :signature signature))
                           (list :status :complete))))))
               (dolist (seed seeds)
                 (dolist (arm '(:sham :disabled))
                   (let ((row (if image
                                  (metered cell-limit (lambda () (flat-rule-cell image identity seed arm)))
                                  (list :status :unstarted))))
                     (when (eq :complete (getf row :status)) (incf complete))
                     (funcall emit (append (list :seed seed :arm arm) opening row)))))
               (list :status (if (= planned complete) :complete :indeterminate)
                     :setup (getf setup :status) :planned planned :complete complete
                     :work used :reservation reserved :available available)))
        (settle-panel-work budget reserved used)))))
