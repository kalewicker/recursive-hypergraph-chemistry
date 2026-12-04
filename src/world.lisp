(in-package #:rhg.engine)

(defstruct (schedule (:constructor make-schedule (anchors candidates carriers)))
  anchors candidates carriers)

(defstruct (interior-anchor (:constructor interior-anchor (path scope ref residents)))
  path scope ref residents)

(defun interior-anchors (world)
  (let ((paths (make-hash-table :test #'eq)))
    (loop for (row parent parent-owner depth) in (child-scopes world)
          for scope = (carrier-scope (vertex-carrier row))
          for path = (append (gethash parent-owner paths) (list (vertex-handle row)))
          do (setf (gethash row paths) path)
             (charge-work :schedule (* 2 (length (entity-table-rows (scope-vertices scope)))))
          when (some (lambda (member) (and member (executable-carrier-p (vertex-carrier member))))
                     (entity-table-rows (scope-vertices scope)))
            append (let ((residents
                            (loop for member across (entity-table-rows (scope-vertices scope))
                                  when member collect (vertex-handle member))))
                     (mapcar (lambda (ref) (interior-anchor path scope ref residents)) residents)))))

(defun neighborhood (world patch)
  (remove-duplicates (cons patch (mapcar (lambda (direction) (cardinal-neighbor world patch direction))
                                        '(1 3 2 0)))))

(defun rebuild-schedule (world)
  (let* ((size (length (world-patches world)))
         (residents (make-array size :initial-element nil))
         (executors (make-array size :initial-element nil))
         (candidates (make-array size :initial-element nil))
         (carriers (make-array size :initial-element nil))
         (rows (entity-table-rows (world-vertices world))))
    (charge-work :schedule (+ size (* 2 (length rows))))
    (loop for row across rows
          when row
            do (push (vertex-handle row) (aref residents (vertex-patch row)))
               (when (executable-carrier-p (vertex-carrier row))
                 (push (vertex-handle row) (aref executors (vertex-patch row)))))
    (flet ((nearby (buckets neighbors)
             (sort (loop for index in neighbors for bucket = (aref buckets index)
                         do (charge-work :schedule (length bucket))
                         append (copy-list bucket))
                   #'< :key #'handle-id)))
      (dotimes (index size)
        (let ((neighbors (neighborhood world index)))
          (setf (aref carriers index) (coerce (nearby executors neighbors) 'vector))
          (when (plusp (length (aref carriers index)))
            (setf (aref candidates index) (nearby residents neighbors))))))
    (let ((root-anchors (loop for row across rows
                              when (and row (plusp (length (aref carriers (vertex-patch row)))))
                                collect (vertex-handle row))))
      (make-schedule (coerce (nconc root-anchors (when (world-interfaces-p world) (interior-anchors world)))
                             'vector)
                     candidates carriers))))

(defun ensure-schedule (world)
  (or (world-schedule world)
      (setf (world-schedule world) (rebuild-schedule world))))

(defun active-anchor-count (world)
  (length (schedule-anchors (ensure-schedule world))))

(defun world-prng-state (world)
  (rhg.util:prng-state (world-prng world)))

(defun world-outcomes (world)
  (sort (loop for event being the hash-keys in (world-outcome-counts world) using (hash-value count)
              collect (cons event count))
        #'string< :key #'car))

(defun commit-observed-reaction (world tx row program payer scope-path)
  (charge-work :readouts)
  (let* ((origin (if scope-path (vertex-patch (vertex-at world (first scope-path))) payer))
         (local (= origin (patch-activity-patch *patch-activity*)))
         (signature (when local
                      ;; The overlay has not yet published any changes to the actor.
                      (let ((bytes (walk-ribbon-prefix (vertex-carrier row))))
                        (charge-work :readouts (length bytes))
                        (observed-signature program bytes)))))
    (let ((status (commit-tx tx)))
      (when (and local (eq status :commit-ok))
        (incf (patch-activity-commits *patch-activity*))
        (incf (gethash signature (patch-activity-signatures *patch-activity*) 0)))
      status)))

(defun ribbon-attempt (world payer self anchor candidates &key scope-path)
  (multiple-value-bind (tx status) (begin-tx world payer :actor self :anchor anchor :scope-path scope-path)
    (unless tx (return-from ribbon-attempt status))
    (unwind-protect
         (let* ((overlay (active-overlay tx))
                (scope (tx-overlay-scope overlay))
                (row (scope-vertex scope self))
                (program (executable-program world row)))
           (unless program (return-from ribbon-attempt :invalid-carrier))
           (let ((result (run-ribbon-frame tx program self anchor candidates)))
             (incf (world-match-checks world) (- +match-limit+ (tx-overlay-match-left overlay)))
             (incf (world-vm-instructions world) (- +vm-limit+ (tx-overlay-vm-left overlay)))
             (setf (world-peak-call-depth world) (max (world-peak-call-depth world) (tx-overlay-peak-frames overlay)))
             (if (eq result :staged)
                 (if *patch-activity* (commit-observed-reaction world tx row program payer scope-path)
                     (commit-tx tx))
                 result)))
      (abort-tx tx))))

(defun contact-neighbors (scope ref)
  (charge-work :schedule +port-slots+)
  (loop for slot below +port-slots+
        for edge = (scope-incidence scope ref slot)
        when edge
          append (mapcar #'endpoint-vertex (hedge-endpoints (row-at (scope-edges scope) (handle-id edge))))))

(defun interior-contacts (world anchor)
  (let* ((scope (interior-anchor-scope anchor))
         (ref (interior-anchor-ref anchor))
         (first-hop (remove-duplicates (contact-neighbors scope ref)))
         (reachable (remove-duplicates
                     (cons ref (append first-hop
                                       (loop for neighbor in first-hop append (contact-neighbors scope neighbor))))))
         (remaining (remove-if (lambda (member) (member member reachable)) (interior-anchor-residents anchor))))
    (charge-work :schedule (+ (length (interior-anchor-residents anchor)) (length reachable)))
    (loop repeat (world-interior-contacts world)
          while remaining
          for picked = (nth (rhg.util:rng-below (world-prng world) (length remaining)) remaining)
          do (charge-work :schedule (length remaining))
             (push picked reachable)
             (setf remaining (remove picked remaining)))
    (sort reachable #'< :key #'handle-id)))

(defun interior-attempt (world anchor)
  (let* ((scope (interior-anchor-scope anchor))
         (ref (interior-anchor-ref anchor))
         (path (interior-anchor-path anchor))
         (contacts (interior-contacts world anchor))
         (executors (remove-if-not (lambda (member)
                                    (executable-carrier-p (vertex-carrier (scope-vertex scope member))))
                                  contacts)))
    (if executors
        (let ((self (nth (rhg.util:rng-below (world-prng world) (length executors)) executors)))
          (values (ribbon-attempt world 0 self ref contacts :scope-path path) ref self path))
        (values :no-carrier ref nil path))))

(defun choose-attempt (world &optional observe-root-proposal)
  (let* ((schedule (ensure-schedule world))
         (anchors (schedule-anchors schedule))
         (rng (world-prng world)))
    (if (zerop (length anchors))
        :empty-active-world
        (let ((anchor (aref anchors (rhg.util:rng-below rng (length anchors)))))
          (if (interior-anchor-p anchor)
              (interior-attempt world anchor)
              (let* ((payer (vertex-patch (vertex-at world anchor)))
                     (carriers (aref (schedule-carriers schedule) payer))
                     (self (aref carriers (rhg.util:rng-below rng (length carriers))))
                     (contacts (aref (schedule-candidates schedule) payer)))
                (when observe-root-proposal (funcall observe-root-proposal payer self anchor contacts))
                (values (ribbon-attempt world payer self anchor contacts)
                        anchor self)))))))

(defun step-world (world &key boundary-traffic patch-activity observe-root-proposal)
  "Advance one attempt. OBSERVE-ROOT-PROPOSAL receives payer, actor, anchor, and
contacts before the attempt fee. The callback must preserve those inputs and
restore any temporary state changes before returning."
  (check-type boundary-traffic (or null boundary-traffic))
  (check-type patch-activity (or null patch-activity))
  (check-type observe-root-proposal (or null function))
  (when (and patch-activity (not (patch-valid-p world (patch-activity-patch patch-activity))))
    (error "Activity meter patch is outside the world."))
  (let ((*boundary-traffic* boundary-traffic)
        (*patch-activity* patch-activity))
    (if (and *lineage-emit* (tracing-world-p world))
        (let ((emit *lineage-emit*) (event nil))
          ;; Finish the outcome and epoch updates before invoking an external sink.
          (multiple-value-prog1
              (let ((*lineage-emit* (lambda (record) (setf event record))))
                (advance-attempt world observe-root-proposal))
            (when event (funcall emit event))))
        (advance-attempt world observe-root-proposal))))

(defun advance-attempt (world &optional observe-root-proposal)
  (when (= (world-attempt-clock world) (1- (ash 1 64)))
    (error "Attempt clock is exhausted."))
  (when (and (world-scratch world) (tx-overlay-ticket (world-scratch world)))
    (error "Cannot step with an open transaction."))
  (charge-work :ticks)
  (incf (world-attempt-clock world))
  (multiple-value-bind (result anchor self scope-path) (choose-attempt world observe-root-proposal)
    (when scope-path (incf (world-scoped-attempts world)))
    (incf (gethash result (world-outcome-counts world) 0))
    (let ((recycled 0))
      (when (zerop (mod (world-attempt-clock world) +fast-epoch-attempts+))
        (incf (world-fast-epoch world))
        (setf recycled (run-fast-resource-epoch world))
        (when (and (world-upkeep-enabled-p world)
                   (zerop (mod (world-fast-epoch world) +fast-epochs-per-upkeep+)))
          (run-upkeep-epoch world)))
      (values result anchor self (copy-list scope-path) recycled))))

(defun run-world (world attempt-limit)
  "Advance until the world's absolute attempt clock reaches ATTEMPT-LIMIT."
  (check-type attempt-limit rhg.util:u64)
  (loop while (< (world-attempt-clock world) attempt-limit)
        do (step-world world))
  (world-attempt-clock world))

(defun populate-ordinary-patches (world seed bonds)
  (let ((rng (rhg.util:make-prng (rhg.util:derive-seed seed #x494E4954))))
    (dotimes (patch (length (world-patches world)))
      (unless (eq :commit-ok
                  (transact world patch
                    (lambda (tx)
                      (dotimes (pair 8)
                        (multiple-value-bind (a-status a) (tx-new-atom tx (rhg.util:rng-below rng 2))
                          (assert (eq :staged a-status))
                          (multiple-value-bind (b-status b) (tx-new-atom tx (rhg.util:rng-below rng 2))
                            (assert (eq :staged b-status))
                            (when (< pair bonds)
                              (assert (eq :staged (tx-add-edge tx (list a 0) (list b 0)))))))))))
        (error "Initializer could not build patch ~D." patch)))))

(defun configure-smoke-sources (world placements sources)
  (loop for patch across (world-patches world) for id from 0
        do (setf (patch-source-rate patch)
                 (ecase sources
                   (:heterogeneous (if (member id placements) 64 0))
                   (:uniform 16)))))

(defparameter *smoke-seed-patches* '(0 2 8 10))

(defun make-e01-smoke-world (seed &key (fixed-ribbons t) (upkeep t) (sources :heterogeneous)
                                       (decoder-mode :strict) (editable-ribbons t) (cache t))
  (let ((world (make-flat-world :width 4 :height 4 :seed seed :upkeep upkeep
                                :decoder-mode decoder-mode :editable-ribbons editable-ribbons :cache cache
                                :reserves (loop for patch below 16 collect (list patch 80 192 320)))))
    (populate-ordinary-patches world seed 4)
    (configure-smoke-sources world *smoke-seed-patches* sources)
    (when fixed-ribbons
      (dolist (patch *smoke-seed-patches*)
        (install-ribbon world patch *s1-flip*)
        (install-ribbon world patch *s2-bond*)))
    (validate-world world)
    world))

(defun make-e02-smoke-world (seed &key (b1 t) (upkeep t) (sources :heterogeneous)
                                       (decoder-mode :strict) (editable-ribbons t) hierarchy interfaces (interior-contacts 0) calls (cache t))
  (let* ((matter (loop for patch below 16
                       collect (if (member patch *smoke-seed-patches*) 256 48)))
         ;; Paid ordinary initialization uses 57 U at each patch.
         (world (make-flat-world :width 4 :height 4 :seed seed :upkeep upkeep
                                 :decoder-mode decoder-mode :editable-ribbons editable-ribbons
                                 :hierarchy hierarchy :interfaces interfaces :interior-contacts interior-contacts
                                 :calls calls :cache cache
                                 :reserves (loop for m in matter for patch from 0
                                                 collect (list patch m 185 327)))))
    (populate-ordinary-patches world seed 8)
    (configure-smoke-sources world *smoke-seed-patches* sources)
    (when b1
      (dolist (patch *smoke-seed-patches*)
        (dolist (seed *b1-catalog*)
          (install-ribbon world patch (cdr seed)))))
    (validate-world world)
    world))

(defun install-composition-witness (world patch composition)
  (let ((caller (install-ribbon world patch (ecase composition
                                              (:calls *composition-caller*)
                                              (:expanded *composition-expanded*))))
        (first (install-ribbon world patch *composition-set*))
        (second (install-ribbon world patch *composition-flip-retag*)))
    (assert (eq :commit-ok
                (transact world patch
                  (lambda (tx)
                    (assert (eq :staged (tx-add-edge tx (list caller 0) (list first 0))))
                    (tx-add-edge tx (list caller 1) (list second 0))))))
    (values caller first second)))

(defun make-e03-smoke-world (seed &key (composition :calls) (upkeep t) (sources :heterogeneous)
                                       (decoder-mode :strict) (editable-ribbons nil) (cache t))
  (let ((world (make-e02-smoke-world seed :b1 nil :upkeep upkeep :sources sources
                                     :decoder-mode decoder-mode :editable-ribbons editable-ribbons
                                     :calls (eq composition :calls) :cache cache)))
    (dolist (patch *smoke-seed-patches*)
      (install-composition-witness world patch composition))
    (validate-world world)
    world))

(defun make-world (config)
  (let ((seed (rhg.config:config-seed config))
        (experiment (rhg.config:config-experiment config))
        (initialization (rhg.config:config-initialization config))
        (options (list :upkeep (rhg.config:config-upkeep-p config)
                       :decoder-mode (rhg.config:config-decoder-mode config)
                       :editable-ribbons (rhg.config:config-editable-ribbons-p config)
                       :cache (rhg.config:config-cache-p config))))
    (cond ((string= "E00" experiment) (apply #'make-flat-world :seed seed options))
          ((string= "E01" experiment)
           (apply #'make-e01-smoke-world seed :fixed-ribbons (eq :fixed-ribbons initialization)
                  :sources (rhg.config:config-sources config) options))
          ((string= "E03" experiment)
           (apply #'make-e03-smoke-world seed :composition (rhg.config:config-composition config)
                  :sources (rhg.config:config-sources config) options))
          (t (apply #'make-e02-smoke-world seed :b1 (eq :b1 initialization)
                    :hierarchy (not (null (member experiment '("E04" "E05") :test #'string=)))
                    :interfaces (string= "E05" experiment)
                    :interior-contacts (rhg.config:config-interior-contacts config) :sources (rhg.config:config-sources config) options)))))
