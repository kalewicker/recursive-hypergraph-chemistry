(defpackage #:rhg.engine
  (:use #:cl)
  (:export #:make-world #:make-flat-world #:step-world #:run-world
           #:world-attempt-clock #:world-prng-state #:validate-world
           #:handle-id #:handle-generation #:atom-state #:port-edge
           #:patch-balances #:inventory #:install-ribbon #:ribbon-bytes #:ribbon-version
           #:world-outcomes #:active-anchor-count #:physical-inventory
           #:world-fast-epoch #:world-upkeep-epoch #:world-maintenance
           #:world-upkeep-enabled-p #:checkpoint-world #:restore-world
           #:begin-tx #:commit-tx #:abort-tx #:transact
           #:tx-flip #:tx-set-bit #:tx-new-atom #:tx-delete-atom
           #:tx-add-edge #:tx-delete-edge #:tx-edit-data #:tx-copy-slice #:tx-set-role #:tx-move))

(in-package #:rhg.engine)

(defconstant +primitive-ports+ 4)
(defconstant +edit-limit+ 32)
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
  (port 0 :type (integer 0 3) :read-only t))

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

(defstruct (scope (:constructor make-root-scope (vertices edges ports)))
  vertices edges ports)

(defstruct (binding (:include upkeep-record) (:constructor make-binding (target direction)))
  target direction)

(defstruct (carrier (:include upkeep-record) (:constructor make-carrier (scope bindings pool)))
  scope bindings pool
  (version 0 :type (integer 0))
  ;; Cached strict decode. Maintenance invalidates it when incidence changes.
  (program :unread))

(defstruct (ledger (:constructor make-ledger (matter tokens)))
  (matter 0 :type (integer 0) :read-only t)
  (tokens 0 :type (integer 0) :read-only t))

(defparameter *maintenance-keys*
  #(:payments :misses :root-edges-lost :ribbon-links-lost :bindings-lost :shells-lost :peak-patch-overflow))

(defstruct (world (:constructor %make-world (prng width height patches root ledger upkeep-enabled-p)))
  (prng (rhg.util:make-prng 0) :type rhg.util:prng :read-only t)
  (attempt-clock 0 :type rhg.util:u64)
  (fast-epoch 0 :type rhg.util:u64)
  width height patches root ledger
  (upkeep-enabled-p t :type boolean :read-only t)
  (maintenance-counts (make-array (length *maintenance-keys*) :initial-element 0))
  scratch schedule
  (outcome-counts (make-hash-table :test #'eq)))

(defun make-flat-world (&key (width 16) (height 16) (seed 0) reserves (upkeep t))
  "Create a root grid. Each reserve is (row-major patch-id matter active spent)."
  (check-type width (integer 1 256))
  (check-type height (integer 1 256))
  (check-type seed rhg.util:u64)
  (check-type upkeep boolean)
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
                  (make-array (* +primitive-ports+ capacity) :initial-element nil))))
      (%make-world (rhg.util:make-prng seed) width height patches root
                   (make-ledger matter tokens) upkeep))))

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

(defun vertex-at (world ref)
  (when (and (handle-p ref) (eq (handle-kind ref) :vertex)
             (< (handle-id ref) (length (entity-table-rows (world-vertices world)))))
    (let ((row (row-at (world-vertices world) (handle-id ref))))
      (when (and row (eq (vertex-handle row) ref))
        row))))

(defun port-index (vertex port)
  (+ (* +primitive-ports+ (handle-id vertex)) port))

(defun atom-state (world ref)
  "Return the live atom's bit, or NIL for a stale reference."
  (let ((row (vertex-at world ref)))
    (when (and row (not (vertex-carrier row))) (vertex-state row))))

(defun vertex-port-p (row port)
  (and (typep port '(integer 0 3))
       (or (null (vertex-carrier row))
           (and (< port 2) (aref (carrier-bindings (vertex-carrier row)) port)))))

(defun port-edge (world ref port)
  (check-type port (integer 0 3))
  (let ((row (vertex-at world ref)))
    (when (and row (vertex-port-p row port))
      (aref (world-ports world) (port-index ref port)))))

(defun patch-balances (world index)
  "Return inactive matter, active energy, and spent energy as three values."
  (let ((patch (aref (world-patches world) index)))
    (values (patch-matter patch) (patch-active patch) (patch-spent patch))))

(defun physical-inventory (world)
  "Return total atoms, edges, shells, and bindings, including fixed ribbons."
  (let ((atoms 0) (edges (table-live-count (world-edges world))) (shells 0) (bindings 0))
    (loop for row across (entity-table-rows (world-vertices world))
          when row
            do (let ((carrier (vertex-carrier row)))
                 (if carrier
                     (let ((scope (carrier-scope carrier)))
                       (incf shells)
                       (incf atoms (table-live-count (scope-vertices scope)))
                       (incf edges (table-live-count (scope-edges scope)))
                       (incf bindings (count-if #'identity (carrier-bindings carrier))))
                     (incf atoms))))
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
