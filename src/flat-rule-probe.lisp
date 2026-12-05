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

(defun commit-flat-attempt (world payer actor anchor contacts)
  (let ((outcome nil) (event nil))
    (rhg.engine:call-with-lineage world
     (lambda () (setf outcome (rhg.engine::ribbon-attempt world payer actor anchor contacts)))
     :window 0 :emit (lambda (record) (setf event record)))
    (rhg.engine:validate-world world)
    (values outcome event)))

(defun preview-flat-attempt (world payer actor anchor contacts)
  ;; One root transaction on the private assay world. The base attempt fee
  ;; is the only live physical write before publication.
  (let* ((pool (aref (rhg.engine::world-patches world) payer))
         (active (rhg.engine::patch-active pool))
         (spent (rhg.engine::patch-spent pool)))
    (multiple-value-bind (tx status) (rhg.engine:begin-tx world payer :actor actor :anchor anchor)
      (unless tx (return-from preview-flat-attempt status))
      (unwind-protect
           (let* ((overlay (rhg.engine::active-overlay tx))
                  (program (rhg.engine::executable-program world (rhg.engine::vertex-at world actor) nil)))
             (unless program (return-from preview-flat-attempt :invalid-carrier))
             (let ((outcome (rhg.engine::run-ribbon-frame tx program actor anchor contacts)))
               (unless (eq outcome :staged) (return-from preview-flat-attempt outcome))
               (let ((vertices (rhg.engine::tx-layer-rows (rhg.engine::tx-overlay-vertices overlay)))
                     (edges (rhg.engine::tx-layer-rows (rhg.engine::tx-overlay-edges overlay))))
                 (values :would-commit
                         (rhg.engine::describe-overlay-effects overlay
                                                               (rhg.engine::sorted-keys vertices)
                                                               (rhg.engine::sorted-keys edges))))))
        (rhg.engine:abort-tx tx)
        (setf (rhg.engine::patch-active pool) active
              (rhg.engine::patch-spent pool) spent)))))

(defun flat-primitive-anchors (world payer contacts)
  (rhg.engine::charge-work :readouts (length contacts))
  (loop for ref in contacts for row = (rhg.engine::vertex-at world ref)
        when (and (= (rhg.engine::vertex-patch row) payer)
                  (null (rhg.engine::vertex-carrier row)))
          collect ref))

(defun draw-flat-anchor (eligible seed)
  (when eligible
    (let ((draw (rhg.util:make-prng (rhg.util:derive-seed seed #x414E43484F52))))
      (nth (rhg.util:rng-below draw (length eligible)) eligible))))

(defun draw-flat-anchor-roster (world payer seeds)
  (let* ((contacts (aref (rhg.engine::schedule-candidates (rhg.engine::ensure-schedule world)) payer))
         (eligible (flat-primitive-anchors world payer contacts)))
    (loop for seed in seeds
          for ref = (draw-flat-anchor eligible seed)
          collect (cons seed (rhg.engine::ref-identity ref))
          do (setf eligible (remove ref eligible)))))

(defun flat-anchor-incidence (world anchor)
  (loop for port below rhg.engine::+primitive-ports+
        for ref = (rhg.engine:port-edge world anchor port)
        do (rhg.engine::charge-work :readouts)
        when ref
          collect (let* ((row (rhg.engine::row-at (rhg.engine::world-edges world) (rhg.engine:handle-id ref)))
                         (endpoints (rhg.engine::hedge-endpoints row)))
                    (rhg.engine::charge-work :readouts (length endpoints))
                    (list :port port :edge (rhg.engine::ref-identity ref)
                          :endpoints
                          (loop for end in endpoints
                                for vertex = (rhg.engine::endpoint-vertex end)
                                for member = (rhg.engine::vertex-at world vertex)
                                collect (list (rhg.engine::ref-identity vertex) (rhg.engine::endpoint-port end)
                                              (rhg.engine::vertex-state member) (rhg.engine::vertex-role member)))))))

(defun flat-rule-cell (fork identity seed arm attempt
                       &key (anchor-identity nil assigned-p) record-state-refs contact-roster)
  (let* ((actor (first (resolve-path fork (list identity))))
         (row (rhg.engine::vertex-at fork actor))
         (payer (rhg.engine::vertex-patch row))
         (carrier (rhg.engine::vertex-carrier row))
         (head (rhg.engine::ribbon-head carrier 0))
         (rows (rhg.engine::entity-table-rows
                (rhg.engine::scope-vertices (rhg.engine::carrier-scope carrier))))
         (scheduled (aref (rhg.engine::schedule-candidates (rhg.engine::ensure-schedule fork)) payer))
         (contacts (if contact-roster
                       (progn
                         (rhg.engine::charge-work :readouts (length scheduled))
                         (remove-if-not (lambda (ref)
                                          (member (rhg.engine::ref-identity ref) contact-roster :test #'equal))
                                        scheduled))
                       scheduled))
         (eligible (flat-primitive-anchors fork payer contacts))
         (anchor (if assigned-p
                     (find anchor-identity eligible :test #'equal :key #'rhg.engine::ref-identity)
                     (draw-flat-anchor eligible seed))))
    (when (and contact-roster (/= (length contacts) (length contact-roster)))
      (return-from flat-rule-cell (list :status :contact-unavailable)))
    (unless anchor
      (return-from flat-rule-cell
        (if assigned-p
            (list :status (if anchor-identity :anchor-unavailable :no-primitive-anchor) :anchor anchor-identity)
            (list :status :no-primitive-anchor))))
    (let* ((before (rhg.engine::vertex-at fork anchor))
           (context (when assigned-p (list :payer payer :incidence (flat-anchor-incidence fork anchor))))
           (index (rhg.engine:handle-id head))
           (token (aref rows index))
           (prng (rhg.engine::world-prng fork))
           (prng-before (rhg.util:prng-state prng)))
      (rhg.engine::charge-work :edits)
      (unwind-protect
           (progn
             (setf (aref rows index) (rhg.engine::token-vertex head (if (eq arm :sham)
                                                                      (rhg.engine::token-byte token) 0))
                   (rhg.util:prng-state prng) (rhg.util:derive-seed seed #x4D41544348))
             (multiple-value-bind (outcome event) (funcall attempt fork payer actor anchor contacts)
               (rhg.engine::charge-work :readouts (+ 1 (length (getf event :vertex-effects))
                                                       (length (getf event :edge-effects))))
               (append (list :status :complete :anchor (rhg.engine::ref-identity anchor)
                             :input (list (rhg.engine::vertex-state before) (rhg.engine::vertex-role before))
                             :outcome outcome :effects (flat-rule-effects event)
                             :syntax-edits (length (getf event :structural-ancestry)))
                       context
                       (when contact-roster
                         (list :contacts (mapcar #'rhg.engine::ref-identity contacts)))
                       (when record-state-refs
                         (list :state-changed-refs
                               (loop for edit in (getf event :vertex-effects)
                                     for before = (getf edit :before)
                                     for after = (getf edit :after)
                                     when (and before after
                                               (/= (getf before :state) (getf after :state)))
                                       collect (getf after :ref)))))))
        (setf (aref rows index) token
              (rhg.util:prng-state prng) prng-before)))))

(defun flat-primitive-row (world identity)
  (let* ((rows (rhg.engine::entity-table-rows (rhg.engine::world-vertices world)))
         (row (when (and identity (< (first identity) (length rows)))
                (aref rows (first identity)))))
    (when (and row (null (rhg.engine::vertex-carrier row))
               (equal identity (rhg.engine::ref-identity (rhg.engine::vertex-handle row))))
      row)))

(defun call-with-flat-ribbon-reversion (fork identity arm reversion run)
  (destructuring-bind (cursor derived ancestral) reversion
    (let* ((ref (first (resolve-path fork (list identity))))
           (carrier (rhg.engine::vertex-carrier (rhg.engine::vertex-at fork ref)))
           (tokens (rhg.engine::ribbon-references carrier 0))
           (target (nth cursor tokens))
           (rows (rhg.engine::entity-table-rows
                  (rhg.engine::scope-vertices (rhg.engine::carrier-scope carrier))))
           (index (when target (rhg.engine:handle-id target)))
           (original (when index (aref rows index)))
           (trial-byte (if (eq arm :ancestral) ancestral derived)))
      (rhg.engine::charge-work :readouts (length tokens))
      (unless (and original (= derived (rhg.engine::token-byte original)))
        (return-from call-with-flat-ribbon-reversion (list :status :ribbon-reversion-unavailable)))
      (rhg.engine::charge-work :edits)
      (unwind-protect
           (progn
             (setf (aref rows index) (rhg.engine::token-vertex target trial-byte))
             (append (funcall run)
                     (list :ribbon-cursor cursor :source-byte derived :trial-byte trial-byte)))
        (setf (aref rows index) original)))))

(defun make-flat-comparison-carrier (carrier bytes)
  "Rebuild an intact ribbon's chain while retaining its boundary and conserving matter."
  (let* ((old-tokens (rhg.engine::ribbon-references carrier 0))
         (old-scope (rhg.engine::carrier-scope carrier))
         (old-bindings (rhg.engine::carrier-bindings carrier))
         (removed (- (length old-tokens) (length bytes))))
    (unless (and old-tokens (<= 0 removed)
                 (notany #'identity (rhg.engine::scope-mailboxes old-scope))
                 (loop for binding across old-bindings for slot from 0
                       always (or (null binding)
                                  (and (< slot 2)
                                       (eq (first old-tokens)
                                           (rhg.engine::endpoint-vertex (rhg.engine::binding-target binding)))
                                       (= (* 2 slot) (rhg.engine::endpoint-port
                                                      (rhg.engine::binding-target binding)))))))
      (return-from make-flat-comparison-carrier nil))
    (let* ((scope (rhg.engine::make-ribbon-scope (coerce bytes '(vector rhg.util:u8))))
           (head (rhg.engine::vertex-handle (rhg.engine::row-at (rhg.engine::scope-vertices scope) 0)))
           (bindings (rhg.engine::empty-bindings))
           (body (rhg.engine::copy-carrier carrier))
           (pool (rhg.engine::copy-patch (rhg.engine::carrier-pool carrier))))
      (rhg.engine::charge-work :state (+ (length old-tokens)
                                        (length (rhg.engine::scope-ports scope))
                                        (length (rhg.engine::scope-mailboxes scope))
                                        (* 3 (+ (length (rhg.engine::entity-table-rows (rhg.engine::scope-vertices scope)))
                                                (length (rhg.engine::entity-table-rows (rhg.engine::scope-edges scope)))))
                                        (length bindings)))
      (loop for binding across old-bindings for slot from 0 when binding
            do (let ((copy (rhg.engine::copy-binding binding)))
                 (setf (rhg.engine::binding-target copy) (rhg.engine::make-endpoint head (* 2 slot))
                       (aref bindings slot) copy)))
      ;; Each removed nonhead token releases one atom and one chain link.
      (incf (rhg.engine::patch-matter pool) (* 2 removed))
      (setf (rhg.engine::carrier-scope body) scope
            (rhg.engine::carrier-bindings body) bindings
            (rhg.engine::carrier-pool body) pool
            (rhg.engine::carrier-program body) :unread
            (rhg.engine::carrier-program-key body) nil)
      body)))

(defun call-with-flat-comparison-carrier (world identity carrier run)
  (let* ((rows (rhg.engine::entity-table-rows (rhg.engine::world-vertices world)))
         (index (first identity))
         (original (aref rows index)))
    (rhg.engine::charge-work :edits)
    (unwind-protect
         (progn
           (setf (aref rows index)
                 (rhg.engine::make-vertex (rhg.engine::vertex-handle original)
                                          (rhg.engine::vertex-patch original)
                                          (rhg.engine::vertex-state original)
                                          (rhg.engine::vertex-role original) carrier))
           (funcall run))
      (setf (aref rows index) original))))

(defun preview-flat-comparison (world payer actor anchor contacts replacement)
  "Preview the selected root proposal and return the trial's final matcher state before restoring it."
  (let* ((prng (rhg.engine::world-prng world))
         (state (rhg.util:prng-state prng)))
    (flet ((preview ()
             (multiple-value-bind (status event) (preview-flat-attempt world payer actor anchor contacts)
               (values status event (rhg.util:prng-state prng)))))
      (unwind-protect
           (if replacement
               (call-with-flat-comparison-carrier world (rhg.engine::ref-identity actor) replacement #'preview)
               (preview))
        (setf (rhg.util:prng-state prng) state)))))

(defun flat-port-zero-partner (anchor event)
  "Read the partner of a single edge addition linking port zero on both endpoints."
  (destructuring-bind (&optional edit &rest other-edits) (getf event :edge-effects)
    (let ((ends (getf (getf edit :after) :endpoints)))
      (when (and (null other-edits) (null (getf edit :before)) (= (length ends) 2)
                 (every (lambda (end) (eql (second end) 0)) ends)
                 (find anchor ends :key #'first :test #'equal))
        (first (find-if-not (lambda (end) (equal anchor (first end))) ends))))))

(defun preview-flat-edge (world payer actor anchor contacts replacement)
  (multiple-value-bind (outcome event)
      (preview-flat-comparison world payer actor anchor contacts replacement)
    (rhg.engine::charge-work :readouts (+ 1 (length (getf event :edge-effects))))
    (list :outcome outcome :partner (flat-port-zero-partner (rhg.engine::ref-identity anchor) event))))

(defun call-with-flat-probe-transaction (world payer actor anchor function)
  "Run a probe against one staged root transaction and refund its attempt fee."
  (let* ((pool (aref (rhg.engine::world-patches world) payer))
         (active (rhg.engine::patch-active pool))
         (spent (rhg.engine::patch-spent pool)))
    (multiple-value-bind (tx status) (rhg.engine:begin-tx world payer :actor actor :anchor anchor)
      (unless tx (return-from call-with-flat-probe-transaction (values nil status 0)))
      (unwind-protect
           (funcall function tx)
        (rhg.engine:abort-tx tx)
        (setf (rhg.engine::patch-active pool) active
              (rhg.engine::patch-spent pool) spent)))))

(defun collect-flat-matches (world payer actor anchor contacts &key fuel (limit 8))
  (call-with-flat-probe-transaction
   world payer actor anchor
   (lambda (tx)
     (let ((program (rhg.engine::executable-program world (rhg.engine::vertex-at world actor) nil))
           (overlay (rhg.engine::active-overlay tx)))
       (if program
           (rhg.engine::collect-matches world payer program actor anchor contacts :overlay overlay
                                        :fuel (or fuel (rhg.engine::tx-overlay-match-left overlay)) :limit limit)
           (values nil :invalid-carrier 0))))))

(defun flat-match-witness-states (count native-state)
  (let ((states (make-array count :initial-element nil)))
    (loop for state below 256
          unless (= state native-state)
            do (let ((index (rhg.util:rng-below (rhg.util:make-prng state) count)))
                 (unless (aref states index) (setf (aref states index) state))))
    (coerce states 'list)))

(defun preview-flat-match-support (world payer actor anchor contacts replacement)
  "Preview one witness for each native matcher choice while restoring the opening state."
  (let* ((rng (rhg.engine::world-prng world))
         (native-state (rhg.util:prng-state rng)))
    (flet ((sample-matches ()
             (multiple-value-bind (matches outcome checks) (collect-flat-matches world payer actor anchor contacts)
               (let* ((count (length matches))
                      (native-index (when matches (rhg.util:rng-below (rhg.util:make-prng native-state) count)))
                      (states (if matches (flat-match-witness-states count native-state)
                                  (list (if (zerop native-state) 1 0))))
                      (choices
                        (loop for state in states for index from 0
                              for choice = (list :index (when matches index) :state state)
                              collect (if state
                                          (progn (setf (rhg.util:prng-state rng) state)
                                                 (append choice (preview-flat-edge world payer actor anchor contacts nil)))
                                          (append choice (list :outcome :unwitnessed :partner nil))))))
                 (list :status :compared :match-outcome outcome :checks checks :native-index native-index
                       :matches (mapcar (lambda (regs) (map 'list #'rhg.engine::ref-identity regs)) matches)
                       :choices choices)))))
      (unwind-protect
           (if replacement
               (call-with-flat-comparison-carrier world (rhg.engine::ref-identity actor) replacement #'sample-matches)
               (sample-matches))
        (setf (rhg.util:prng-state rng) native-state)))))

(defun flat-native-choice (cell)
  (nth (or (getf cell :native-index) 0) (getf cell :choices)))

(defun flat-partner-probability (cell partner)
  (let ((choices (getf cell :choices)))
    (when (and choices (notany (lambda (choice) (eq (getf choice :outcome) :unwitnessed)) choices))
      (/ (count partner choices :test #'equal :key (lambda (choice) (getf choice :partner)))
         (length choices)))))

(defun summarize-flat-partners (groups checks status partner-status target)
  (let* ((rows (loop for (partner . count) in groups
                     collect (list :partner (rhg.engine::ref-identity partner) :count count
                                   :status (gethash partner partner-status))))
         (total (loop for row in rows sum (getf row :count)))
         (legal (remove-if-not (lambda (row) (eq (getf row :status) :staged)) rows))
         (hit (find target legal :test #'equal :key (lambda (row) (getf row :partner)))))
    (list :status status :checks checks :matches total :partners rows
          :target-per-assignment (if hit (/ (getf hit :count) total) 0)
          :target-per-partner (if hit (/ 1 (length legal)) 0))))

(defun flat-edge-match-profile (matches checks status partner-status target)
  (let ((counts (make-hash-table :test #'eq)) (partners nil))
    (rhg.engine::charge-work :readouts (length matches))
    (dolist (regs matches)
      (let ((partner (aref regs 2)))
        (unless (gethash partner counts) (push partner partners))
        (incf (gethash partner counts 0))))
    (summarize-flat-partners (loop for partner in (nreverse partners) collect (cons partner (gethash partner counts)))
                             checks status partner-status target)))

(defun stage-flat-profiled-edge (world payer actor anchor partner)
  (nth-value 1 (call-with-flat-probe-transaction world payer actor anchor
                                           (lambda (tx)
                                             (values nil (rhg.engine:tx-add-edge tx (list anchor 0) (list partner 0)))))))

(defun profile-flat-edge-cap (world payer actor anchor contacts replacement target)
  (flet ((collect-profile ()
           (let* ((program (rhg.engine::executable-program world (rhg.engine::vertex-at world actor) nil))
                  (binders (length (rhg.engine::ribbon-program-binders program)))
                  (bound (1+ (loop for depth from 1 to binders sum (expt (length contacts) depth))))
                  (partner-status (make-hash-table :test #'eq)))
             (assert (equal '(21 4 1 0 2 0) (coerce (rhg.engine::ribbon-program-code program) 'list)))
             (multiple-value-bind (all status checks)
                 (collect-flat-matches world payer actor anchor contacts :fuel bound :limit bound)
               (assert (and (< checks bound) (< (length all) bound)))
               (dolist (regs all)
                 (let ((partner (aref regs 2)))
                   (unless (gethash partner partner-status)
                     (setf (gethash partner partner-status)
                           (stage-flat-profiled-edge world payer actor anchor partner)))))
               (flet ((limited (limit)
                        (multiple-value-bind (matches outcome searched)
                            (collect-flat-matches world payer actor anchor contacts :limit limit)
                          (assert (and (<= (length matches) (length all)) (every #'equalp matches all)))
                          (flat-edge-match-profile matches searched outcome partner-status target))))
                 (list :status :compared
                       :native (limited 8) :check-budget (limited bound)
                       :complete (flat-edge-match-profile all checks status partner-status target)))))))
    (if replacement
        (call-with-flat-comparison-carrier world (rhg.engine::ref-identity actor) replacement #'collect-profile)
        (collect-profile))))

(defun flat-root-change (event)
  "Describe paid root effects with carrier versions and syntax ancestry omitted."
  (flet ((physical-vertex (row)
           (when row
             (list :ref (getf row :ref) :patch (getf row :patch)
                   :state (getf row :state) :role (getf row :role)
                   :carrier (not (null (getf row :ribbon-version)))))))
    (when event
      (let ((vertices
              (loop for edit in (getf event :vertex-effects)
                    for before = (physical-vertex (getf edit :before))
                    for after = (physical-vertex (getf edit :after))
                    unless (equal before after) collect (list before after))))
        (list :vertices vertices :edges (getf event :edge-effects)
              :pools (getf event :staged-pool-delta))))))

(defun call-with-flat-contact-context (fork pair extras context run)
  (rhg.engine::charge-work :readouts 2)
  (destructuring-bind (first-id second-id) extras
    (let* ((first-row (flat-primitive-row fork first-id))
           (second-row (flat-primitive-row fork second-id)))
      (unless (and first-row second-row
                   (= (rhg.engine::vertex-patch first-row)
                      (rhg.engine::vertex-patch second-row)
                      (rhg.engine::vertex-patch (flat-primitive-row fork (first pair))))
                   (zerop (rhg.engine::vertex-role first-row))
                   (zerop (rhg.engine::vertex-role second-row)))
        (return-from call-with-flat-contact-context (list :status :extra-primitive-unavailable)))
      (let* ((rows (rhg.engine::entity-table-rows (rhg.engine::world-vertices fork)))
             (first-ref (rhg.engine::vertex-handle first-row))
             (second-ref (rhg.engine::vertex-handle second-row))
             (first-index (rhg.engine:handle-id first-ref))
             (second-index (rhg.engine:handle-id second-ref))
             (first-bit (if (eq context :two-zero) 0 1))
             (roster (append pair (ecase context
                                    (:endpoints nil) (:one-extra (list first-id))
                                    ((:two-zero :two-with-one) extras)))))
        (rhg.engine::charge-work :edits 2)
        (unwind-protect
             (progn
               (setf (aref rows first-index)
                     (rhg.engine::make-vertex first-ref (rhg.engine::vertex-patch first-row) first-bit)
                     (aref rows second-index)
                     (rhg.engine::make-vertex second-ref (rhg.engine::vertex-patch second-row) 0))
               (append (funcall run roster) (list :extra-bits (list first-bit 0))))
          (setf (aref rows first-index) first-row
                (aref rows second-index) second-row))))))

(defun flat-endpoint-cell (fork identity seed arm anchor-identity partner-identity bits
                          &optional reversion comparison-carrier extras context)
  (rhg.engine::charge-work :readouts 3)
  (let* ((anchor (flat-primitive-row fork anchor-identity))
         (partner (flat-primitive-row fork partner-identity))
         (anchor-ref (when anchor (rhg.engine::vertex-handle anchor)))
         (partner-ref (when partner (rhg.engine::vertex-handle partner)))
         (edge (when anchor (rhg.engine:port-edge fork anchor-ref 0))))
    (unless anchor (return-from flat-endpoint-cell (list :status :anchor-unavailable)))
    (unless (and partner edge (not (eq anchor-ref partner-ref))
                 (eq edge (rhg.engine:port-edge fork partner-ref 0))
                 (= 2 (length (rhg.engine::hedge-endpoints
                               (rhg.engine::row-at (rhg.engine::world-edges fork)
                                                   (rhg.engine:handle-id edge))))))
      (return-from flat-endpoint-cell (list :status :partner-unavailable)))
    (let* ((rows (rhg.engine::entity-table-rows (rhg.engine::world-vertices fork)))
           (anchor-index (rhg.engine:handle-id anchor-ref))
           (partner-index (rhg.engine:handle-id partner-ref)))
      (rhg.engine::charge-work :edits 2)
      (unwind-protect
           (progn
             (setf (aref rows anchor-index)
                   (rhg.engine::make-vertex anchor-ref (rhg.engine::vertex-patch anchor) (first bits)
                                            (rhg.engine::vertex-role anchor))
                   (aref rows partner-index)
                   (rhg.engine::make-vertex partner-ref (rhg.engine::vertex-patch partner) (second bits)
                                            (rhg.engine::vertex-role partner)))
             (flet ((preview (&optional contact-roster)
                      (flat-rule-cell fork identity seed (if (or reversion comparison-carrier) :sham arm)
                                      #'preview-flat-attempt
                                      :anchor-identity anchor-identity :record-state-refs t
                                      :contact-roster contact-roster)))
               (cond (reversion (call-with-flat-ribbon-reversion fork identity arm reversion #'preview))
                     (comparison-carrier
                      (call-with-flat-comparison-carrier
                       fork identity comparison-carrier
                       (lambda ()
                         (if context
                             (call-with-flat-contact-context fork (list anchor-identity partner-identity)
                                                             extras context #'preview)
                             (preview)))))
                     (t (preview)))))
        (setf (aref rows anchor-index) anchor
              (aref rows partner-index) partner)))))

(defun fund-flat-preview (world payer active-floor)
  "Fund the private payer pool from its own spent tokens."
  (let* ((pool (aref (rhg.engine::world-patches world) payer))
         (active (rhg.engine::patch-active pool))
         (spent (rhg.engine::patch-spent pool))
         (required (max 0 (- active-floor active)))
         (available (<= required spent))
         (recycled (if available required 0)))
    (rhg.engine::charge-work :state)
    (incf (rhg.engine::patch-active pool) recycled)
    (decf (rhg.engine::patch-spent pool) recycled)
    (list :status (if available :funded :insufficient-spent)
          :payer payer :active-floor active-floor :opening-active active :opening-spent spent
          :recycled recycled :trial-active (+ active recycled) :trial-spent (- spent recycled))))

(defun run-flat-rule-panel (source identity seeds budget setup-limit cell-limit emit
                            &key preview active-floor anchor-roster partner-identity ribbon-reversion authored-bytes
                              context-extras)
  "Reserve paired flat-world probes. PREVIEW stages each reaction on one restored world."
  (validate-probe-seeds seeds)
  (check-type setup-limit (integer 1))
  (check-type cell-limit (integer 1))
  (check-type active-floor (or null (integer 1)))
  (when (and (or active-floor anchor-roster) (not preview))
    (error "Funding and assigned anchors require staged previews."))
  (when (and anchor-roster (not (eq anchor-roster :draw))
             (not (equal (mapcar #'car anchor-roster) seeds)))
    (error "The anchor roster must have one assignment for each seed, in order."))
  (when partner-identity
    (unless (and anchor-roster (not (eq anchor-roster :draw))
                 (rhg.engine::checkpoint-identity-p partner-identity nil)
                 (every (lambda (entry) (rhg.engine::checkpoint-identity-p (cdr entry) nil)) anchor-roster))
      (error "An endpoint panel requires generation-qualified anchor and partner assignments.")))
  (when ribbon-reversion
    (destructuring-bind (cursor derived ancestral) ribbon-reversion
      (unless (and partner-identity (typep cursor '(integer 1))
                   (typep derived '(unsigned-byte 7)) (typep ancestral '(unsigned-byte 7))
                   (/= derived ancestral))
        (error "A ribbon reversion requires an endpoint pair and distinct nonhead token values."))))
  (when authored-bytes
    (unless (and partner-identity (null ribbon-reversion)
                 (typep authored-bytes 'list)
                 (<= 1 (length authored-bytes) rhg.engine::+patch-cap+)
                 (every (lambda (byte) (typep byte '(unsigned-byte 7))) authored-bytes))
      (error "An authored comparison requires an endpoint pair and valid ribbon bytes.")))
  (when context-extras
    (unless (and authored-bytes (= 2 (length context-extras))
                 (every (lambda (identity) (rhg.engine::checkpoint-identity-p identity nil)) context-extras)
                 (not (equal (first context-extras) (second context-extras)))
                 (not (member partner-identity context-extras :test #'equal))
                 (notany (lambda (entry) (member (cdr entry) context-extras :test #'equal)) anchor-roster))
      (error "A contact-context panel requires two distinct extra primitives outside its endpoints.")))
  (unless (and (eq :strict (rhg.engine:world-decoder-mode source))
               (not (rhg.engine:world-hierarchy-p source))
               (not (rhg.engine:world-interfaces-p source))
               (not (rhg.engine:world-calls-p source)))
    (error "The flat-rule panel requires a strict flat world without interfaces or calls."))
  (let* ((conditions (cond (context-extras '((:endpoints 0 1) (:one-extra 0 1)
                                             (:two-zero 0 1) (:two-with-one 0 1)))
                           ((or ribbon-reversion authored-bytes) '((nil 0 0) (nil 0 1)))
                           (partner-identity '((nil 0 0) (nil 0 1) (nil 1 0) (nil 1 1)))
                           (t '(nil))))
         (arms (cond (ribbon-reversion '(:sham :ancestral))
                     (authored-bytes '(:sham :authored))
                     (t '(:sham :disabled))))
         (planned (* 2 (length seeds) (length conditions)))
         (reserved (+ setup-limit (* planned cell-limit)))
         (used 0) (complete 0)
        (image nil) (opening nil) (fork nil) (funding nil) (comparison nil)
        (assigned (unless (eq anchor-roster :draw) anchor-roster)))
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
                        (block setup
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
                           (let ((snapshot (rhg.engine::snapshot-world source)))
                             (when preview (setf fork (rhg.engine::restore-snapshot snapshot)))
                             (setf opening (list :checksum (rhg.engine::snapshot-checksum snapshot)
                                                 :attempt (rhg.engine:world-attempt-clock source)
                                                 :actor (rhg.engine::carrier-identity row) :signature signature))
                             (when active-floor
                               (setf funding (fund-flat-preview fork (rhg.engine::vertex-patch row) active-floor)))
                             (if (eq :insufficient-spent (getf funding :status))
                                 (list :status :insufficient-spent)
                                 (progn
                                   ;; Charge shared schedule construction to setup.
                                   (when funding (rhg.engine::ensure-schedule fork))
                                   (when (eq anchor-roster :draw)
                                     (setf assigned (draw-flat-anchor-roster
                                                     fork (rhg.engine::vertex-patch row) seeds)))
                                   (when authored-bytes
                                     (let* ((carrier (rhg.engine::vertex-carrier row))
                                            (derived (coerce (rhg.engine::walk-ribbon carrier) 'list))
                                            (sham (make-flat-comparison-carrier carrier derived))
                                            (authored (make-flat-comparison-carrier carrier authored-bytes)))
                                       (unless (and sham authored)
                                         (return-from setup (list :status :baseline-unavailable)))
                                       (setf comparison (list (cons :sham sham) (cons :authored authored)))))
                                   (setf image snapshot)
                                   (list :status :complete))))))))))
               (dolist (seed seeds)
                 (let ((anchor (cdr (assoc seed assigned))))
                   (dolist (condition conditions)
                    (let ((context (car condition)) (bits (cdr condition)))
                     (dolist (arm arms)
                       (let ((row
                               (if image
                                   (metered cell-limit
                                     (lambda ()
                                       (cond (bits (flat-endpoint-cell fork identity seed arm anchor partner-identity
                                                                       bits ribbon-reversion
                                                                       (cdr (assoc arm comparison))
                                                                       context-extras context))
                                             (anchor-roster
                                              (flat-rule-cell fork identity seed arm #'preview-flat-attempt
                                                              :anchor-identity anchor))
                                             (preview (flat-rule-cell fork identity seed arm #'preview-flat-attempt))
                                             (t (flat-rule-cell (rhg.engine::restore-snapshot
                                                                 (rhg.engine::copy-checkpoint-state image))
                                                                identity seed arm #'commit-flat-attempt)))))
                                   (list :status :unstarted))))
                         (when (eq :complete (getf row :status)) (incf complete))
                         (funcall emit (append (list :seed seed :arm arm) opening row
                                               (when (and assigned (not (member :anchor row)))
                                                 (list :anchor anchor))
                                               (when bits (list :partner partner-identity :endpoint-bits bits))
                                               (when context (list :context context :extra-primitives context-extras))))))))))
               (append (list :status (if (= planned complete) :complete :indeterminate)
                             :setup (getf setup :status) :planned planned :complete complete
                             :work used :reservation reserved :available available)
                       (when funding (list :funding funding))
                       (when anchor-roster (list :anchor-roster assigned)))))
        (settle-panel-work budget reserved used)))))
