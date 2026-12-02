(defpackage #:rhg.engine
  (:use #:cl)
  (:export #:make-world #:make-flat-world #:step-world #:run-world #:capture-world #:capture-rule-population
           #:make-boundary-traffic #:boundary-traffic-values #:+fast-epoch-attempts+
           #:make-patch-activity #:patch-activity-values
           #:+work-schema+ #:make-work-meter #:call-with-work-meter #:work-meter-total #:work-counts #:work-exhausted
           #:world-attempt-clock #:world-prng-state #:validate-world
           #:handle-id #:handle-generation #:atom-state #:port-edge
           #:patch-balances #:inventory #:install-ribbon #:ribbon-bytes #:ribbon-version
           #:world-outcomes #:active-anchor-count #:physical-inventory
           #:world-fast-epoch #:world-upkeep-epoch #:world-maintenance
           #:world-upkeep-enabled-p #:checkpoint-world #:restore-world
           #:world-decoder-mode #:world-editable-ribbons-p #:world-calls-p #:world-cache-p #:world-call-metrics
           #:world-hierarchy-p #:world-interfaces-p #:world-containment-depth #:world-scoped-attempts #:world-ribbon-events #:world-ribbon-event-count
           #:world-ribbon-origin-count
           #:call-with-lineage #:lineage-count #:lineage-events
           #:begin-tx #:commit-tx #:abort-tx #:transact
           #:tx-flip #:tx-set-bit #:tx-new-atom #:tx-delete-atom
           #:scope-children #:scope-port-edge #:scope-balances #:scope-binding #:scope-mailbox
           #:tx-encap2 #:tx-release #:tx-bind #:tx-unbind #:tx-send #:tx-recv #:tx-transfer
           #:tx-add-edge #:tx-delete-edge #:tx-edit-data #:tx-copy-slice #:tx-set-role #:tx-move))

(in-package #:rhg.engine)

(defconstant +primitive-ports+ 4)
(defconstant +port-slots+ 8)
(defconstant +edit-limit+ 32)
(defconstant +match-limit+ 256)
(defconstant +vm-limit+ 512)
(defconstant +call-depth-limit+ 8)
(defconstant +patch-cap+ 64)

(defstruct (handle (:constructor make-handle (id generation kind)))
  (id 0 :type fixnum :read-only t)
  (generation 1 :type (integer 1) :read-only t)
  (kind :vertex :type (member :vertex :edge) :read-only t))

(defstruct (vertex (:constructor make-vertex (handle patch state &optional (role 0) carrier)))
  (handle nil :type handle :read-only t)
  (patch 0 :type fixnum :read-only t)
  (state 0 :type bit :read-only t)
  (role 0 :type rhg.util:role-code :read-only t)
  (carrier nil :read-only t))

(defstruct (endpoint (:constructor make-endpoint (vertex port)))
  (vertex nil :type handle :read-only t)
  (port 0 :type (integer 0 7) :read-only t))

(defstruct upkeep-record
  (misses 0 :type (integer 0 4)))

(defstruct (hedge (:include upkeep-record) (:constructor make-hedge (handle payer endpoints)))
  (handle nil :type handle :read-only t)
  (payer 0 :type fixnum :read-only t)
  (endpoints nil :type list :read-only t))

(defstruct patch
  (matter 0 :type (integer 0))
  (active 0 :type (integer 0))
  (spent 0 :type (integer 0))
  (source-rate 0 :type (integer 0))
  (children 0 :type (integer 0)))

(defstruct (entity-table (:constructor %make-entity-table (rows generations free)))
  rows generations free)

(defun make-entity-table (capacity)
  (let ((free (make-array capacity :element-type 'fixnum :fill-pointer capacity)))
    (dotimes (index capacity)
      (setf (aref free index) (- capacity index 1)))
    (%make-entity-table (make-array capacity :initial-element nil)
                        (make-array capacity :initial-element 0)
                        free)))

(defstruct (scope (:constructor make-root-scope
                       (vertices edges ports
                        &optional (mailboxes (make-array (length ports) :initial-element nil)))))
  vertices edges ports mailboxes)

(defstruct (binding (:include upkeep-record) (:constructor make-binding (target direction)))
  target direction)

(defun empty-bindings ()
  (make-array +port-slots+ :initial-element nil))

(defstruct (carrier (:include upkeep-record) (:constructor make-carrier (scope bindings pool)))
  scope bindings pool
  (version 0 :type (integer 0))
  ;; Cached strict decode. Maintenance invalidates it when incidence changes.
  (program :unread)
  program-key)

(defstruct (ledger (:constructor make-ledger (matter tokens)))
  (matter 0 :type (integer 0) :read-only t)
  (tokens 0 :type (integer 0) :read-only t))

(defstruct boundary-traffic
  (signals 0) (paid-active 0) (paid-matter 0) (seeped-active 0) (vented-spent 0))

(defvar *boundary-traffic* nil)

(defstruct (patch-activity (:constructor make-patch-activity (patch)))
  (patch 0 :type (integer 0) :read-only t)
  (paid-in 0) (paid-out 0) (recycled 0) (commits 0)
  (signatures (make-hash-table :test #'equal) :read-only t))

(defvar *patch-activity* nil)

(defun patch-activity-values (activity)
  (list :paid-in (patch-activity-paid-in activity) :paid-out (patch-activity-paid-out activity)
        :recycled (patch-activity-recycled activity) :local-commits (patch-activity-commits activity)
        :local-rule-diversity (hash-table-count (patch-activity-signatures activity))))

(defun boundary-traffic-values (traffic)
  (list :signals (boundary-traffic-signals traffic)
        :paid-active (boundary-traffic-paid-active traffic)
        :paid-matter (boundary-traffic-paid-matter traffic)
        :seeped-active (boundary-traffic-seeped-active traffic)
        :vented-spent (boundary-traffic-vented-spent traffic)))

(defparameter *maintenance-keys*
  #(:payments :misses :root-edges-lost :ribbon-links-lost :bindings-lost :shells-lost :peak-patch-overflow))

(defconstant +ribbon-event-window+ 256)
(defparameter *ribbon-event-origins* #(:endogenous :fixture :maintenance))

(defstruct (world (:constructor %make-world (prng width height patches root ledger upkeep-enabled-p decoder-mode editable-ribbons-p hierarchy-p interfaces-p interior-contacts calls-p cache-p)))
  (prng (rhg.util:make-prng 0) :type rhg.util:prng :read-only t)
  (attempt-clock 0 :type rhg.util:u64)
  (fast-epoch 0 :type rhg.util:u64)
  width height patches root ledger
  (upkeep-enabled-p t :type boolean :read-only t)
  (decoder-mode :strict :type (member :strict :forgiving) :read-only t)
  (editable-ribbons-p t :type boolean :read-only t)
  (hierarchy-p nil :type boolean :read-only t)
  (interfaces-p nil :type boolean :read-only t)
  (interior-contacts 0 :type (integer 0 8) :read-only t)
  (scoped-attempts 0 :type rhg.util:u64)
  (calls-p nil :type boolean :read-only t)
  (cache-p t :type boolean :read-only t)
  (match-checks 0 :type (integer 0))
  (vm-instructions 0 :type (integer 0))
  (committed-calls 0 :type (integer 0))
  (peak-call-depth 0 :type (integer 0 8))
  (ribbon-event-count 0 :type (integer 0))
  (ribbon-origin-counts (make-array (length *ribbon-event-origins*) :initial-element 0))
  (ribbon-event-window (make-array +ribbon-event-window+ :initial-element nil))
  (maintenance-counts (make-array (length *maintenance-keys*) :initial-element 0))
  scratch schedule
  (outcome-counts (make-hash-table :test #'eq)))

(defun make-flat-world (&key (width 16) (height 16) (seed 0) reserves (upkeep t) (decoder-mode :strict) (editable-ribbons t) hierarchy interfaces (interior-contacts 0) calls (cache t))
  "Create a root grid. Each reserve is (row-major patch-id matter active spent)."
  (check-type width (integer 1 256))
  (check-type height (integer 1 256))
  (check-type seed rhg.util:u64)
  (check-type upkeep boolean)
  (check-type decoder-mode (member :strict :forgiving))
  (check-type editable-ribbons boolean)
  (check-type hierarchy boolean)
  (check-type interfaces boolean)
  (check-type interior-contacts (integer 0 8))
  (check-type calls boolean)
  (check-type cache boolean)
  (let ((patches (make-array (* width height)))
        (configured (make-hash-table))
        (matter 0)
        (tokens 0))
    (dotimes (index (length patches))
      (setf (aref patches index) (make-patch)))
    (dolist (reserve reserves)
      (destructuring-bind (index m u w) reserve
        (unless (typep index `(integer 0 ,(1- (length patches))))
          (error "Invalid patch index ~S." index))
        (when (gethash index configured)
          (error "Duplicate initial reserve for patch ~D." index))
        (check-type m (integer 0))
        (check-type u (integer 0))
        (check-type w (integer 0))
        (setf (gethash index configured) t
              (aref patches index) (make-patch :matter m :active u :spent w))
        (incf matter m)
        (incf tokens (+ u w))))
    ;; New objects cannot reuse slots deleted in the same transaction.
    (let* ((capacity (+ matter +edit-limit+))
           (root (make-root-scope
                  (make-entity-table capacity) (make-entity-table capacity)
                  (make-array (* +port-slots+ capacity) :initial-element nil))))
      (%make-world (rhg.util:make-prng seed) width height patches root
                   (make-ledger matter tokens) upkeep decoder-mode editable-ribbons hierarchy interfaces interior-contacts calls cache))))

(defun world-vertices (world)
  (scope-vertices (world-root world)))

(defun world-edges (world)
  (scope-edges (world-root world)))

(defun world-ports (world)
  (scope-ports (world-root world)))

(defun patch-valid-p (world index)
  (and (typep index 'fixnum) (<= 0 index) (< index (length (world-patches world)))))

(defun patches-local-p (world a b)
  (let ((width (world-width world))
        (height (world-height world)))
    (multiple-value-bind (ay ax) (floor a width)
      (multiple-value-bind (by bx) (floor b width)
        (let ((dx (abs (- ax bx)))
              (dy (abs (- ay by))))
          (<= (+ (min dx (- width dx)) (min dy (- height dy))) 1))))))

(defun cardinal-neighbor (world patch direction)
  (let ((width (world-width world)) (height (world-height world)))
    (multiple-value-bind (y x) (floor patch width)
      (ecase direction
        (0 (+ (* (mod (1- y) height) width) x))
        (1 (+ (* y width) (mod (1+ x) width)))
        (2 (+ (* (mod (1+ y) height) width) x))
        (3 (+ (* y width) (mod (1- x) width)))))))

(defun row-at (table id)
  (aref (entity-table-rows table) id))

(defun scope-vertex (scope ref)
  (let ((table (scope-vertices scope)))
    (when (and (handle-p ref) (eq (handle-kind ref) :vertex)
               (< (handle-id ref) (length (entity-table-rows table))))
      (let ((row (row-at table (handle-id ref))))
        (when (and row (eq (vertex-handle row) ref))
          row)))))

(defun vertex-at (world ref)
  (scope-vertex (world-root world) ref))

(defun owner-at-path (world path)
  (let ((scope (world-root world)) (row nil))
    (dolist (ref path row)
      (setf row (scope-vertex scope ref))
      (unless (and row (vertex-carrier row)) (return nil))
      (setf scope (carrier-scope (vertex-carrier row))))))

(defun scope-at-path (world path)
  (if path
      (let ((owner (owner-at-path world path)))
        (unless owner (error "Stale or invalid scope path."))
        (carrier-scope (vertex-carrier owner)))
      (world-root world)))

(defun scope-children (world path)
  (loop for row across (entity-table-rows (scope-vertices (scope-at-path world path)))
        when row collect (vertex-handle row)))

(defun scope-balances (world path)
  (let ((owner (owner-at-path world path)))
    (unless owner (error "Scope balances require a live shell path."))
    (let ((pool (carrier-pool (vertex-carrier owner))))
      (values (patch-matter pool) (patch-active pool) (patch-spent pool)))))

(defun scope-binding (world path port)
  (check-type port (integer 0 7))
  (let ((owner (owner-at-path world path)))
    (unless owner (error "Bindings require a live shell path."))
    (let ((binding (aref (carrier-bindings (vertex-carrier owner)) port)))
      (when binding
        (let ((endpoint (binding-target binding)))
          (values (endpoint-vertex endpoint) (endpoint-port endpoint) (binding-direction binding)))))))

(defun scope-incidence (scope ref port)
  (aref (scope-ports scope) (port-index ref port)))

(defun scope-port-edge (world path ref port)
  (check-type port (integer 0 7))
  (let* ((scope (scope-at-path world path))
         (row (scope-vertex scope ref)))
    (when (and row (vertex-port-p row port))
      (scope-incidence scope ref port))))

(defun port-index (vertex port)
  (+ (* +port-slots+ (handle-id vertex)) port))

(defun atom-state (world ref)
  "Return the live atom's bit, or NIL for a stale reference."
  (let ((row (vertex-at world ref)))
    (when (and row (not (vertex-carrier row))) (vertex-state row))))

(defun vertex-port-p (row port)
  (and (typep port '(integer 0 7))
       (let ((carrier (vertex-carrier row)))
         (if carrier (aref (carrier-bindings carrier) port) (< port +primitive-ports+)))))

(defun scope-mailbox (world path ref port)
  "Read the bit in a live port's mailbox, or NIL when empty."
  (check-type port (integer 0 7))
  (let* ((scope (scope-at-path world path))
         (row (scope-vertex scope ref)))
    (when (and row (vertex-port-p row port))
      (let ((value (aref (scope-mailboxes scope) (port-index ref port))))
        (when value (logand value 1))))))

(defun port-edge (world ref port)
  (scope-port-edge world nil ref port))

(defun patch-balances (world index)
  "Return inactive matter, active energy, and spent energy as three values."
  (let ((patch (aref (world-patches world) index)))
    (values (patch-matter patch) (patch-active patch) (patch-spent patch))))

(defun child-scopes (world)
  "Return shell locations in stable preorder as (row parent-scope parent-owner depth)."
  (labels ((direct (scope owner depth)
             (loop for row across (entity-table-rows (scope-vertices scope))
                   when (and row (vertex-carrier row))
                     collect (list row scope owner depth))))
    (loop with pending = (direct (world-root world) nil 1)
          with seen = (make-hash-table :test #'eq)
          while pending
          for location = (pop pending)
          collect location
          do (destructuring-bind (row scope owner depth) location
               (declare (ignore scope owner))
               (let ((child (carrier-scope (vertex-carrier row))))
                 (assert (and (not (eq child (world-root world))) (not (gethash child seen))))
                 (setf (gethash child seen) t
                       pending (nconc (direct child row (1+ depth)) pending)))))))

(defun location-parent-pool (world row parent-owner &optional root-payer)
  (if parent-owner
      (carrier-pool (vertex-carrier parent-owner))
      (aref (world-patches world) (or root-payer (vertex-patch row)))))

(defun world-containment-depth (world)
  (reduce #'max (child-scopes world) :key #'fourth :initial-value 0))

(defun physical-inventory (world)
  "Return the total atoms, edges, shells, and bindings across all scopes."
  (let ((atoms (table-live-count (world-vertices world)))
        (edges (table-live-count (world-edges world))) (shells 0) (bindings 0))
    (dolist (location (child-scopes world))
      (let* ((carrier (vertex-carrier (first location)))
             (scope (carrier-scope carrier)))
        (incf shells)
        (incf atoms (1- (table-live-count (scope-vertices scope))))
        (incf edges (table-live-count (scope-edges scope)))
        (incf bindings (count-if #'identity (carrier-bindings carrier)))))
    (values atoms edges shells bindings)))

(defun table-live-count (table)
  (- (length (entity-table-rows table)) (length (entity-table-free table))))

(defun inventory (world)
  "Return live root vertex and edge counts."
  (values (table-live-count (world-vertices world)) (table-live-count (world-edges world))))

(defun erase-stored-row (table ref)
  (setf (aref (entity-table-rows table) (handle-id ref)) nil)
  (vector-push (handle-id ref) (entity-table-free table)))

(defun detach-edge (scope edge)
  (dolist (end (hedge-endpoints edge))
    (setf (aref (scope-ports scope) (port-index (endpoint-vertex end) (endpoint-port end))) nil))
  (erase-stored-row (scope-edges scope) (hedge-handle edge)))

(defun ref-identity (ref)
  (when ref (list (handle-id ref) (handle-generation ref))))

(defun carrier-identity (row)
  (when row
    (append (ref-identity (vertex-handle row)) (list (carrier-version (vertex-carrier row))))))

(defun world-call-metrics (world)
  (list :committed-calls (world-committed-calls world)
        :peak-frames (world-peak-call-depth world)
        :match-checks (world-match-checks world)
        :vm-instructions (world-vm-instructions world)))

(defun world-ribbon-origin-count (world origin)
  (aref (world-ribbon-origin-counts world) (position origin *ribbon-event-origins*)))

(defun publish-ribbon-event (world event)
  (let ((index (world-ribbon-event-count world)))
    (setf (aref (world-ribbon-event-window world) (mod index +ribbon-event-window+)) event)
    (incf (world-ribbon-event-count world))
    (incf (aref (world-ribbon-origin-counts world) (position (getf event :origin) *ribbon-event-origins*)))))

(defun world-ribbon-events (world)
  (let ((count (world-ribbon-event-count world)))
    (loop for index from (max 0 (- count +ribbon-event-window+)) below count
          collect (copy-tree (aref (world-ribbon-event-window world) (mod index +ribbon-event-window+))))))

(defun make-ribbon-event (world origin operation target new-version &key actor anchor source details scope-path)
  (list :attempt (world-attempt-clock world) :origin origin :operation operation
        :target (carrier-identity target) :new-version new-version
        :actor actor :anchor anchor :source source :details details :scope-path scope-path))
