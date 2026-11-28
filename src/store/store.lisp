(defpackage #:rhg.engine
  (:use #:cl)
  (:export #:make-world #:make-flat-world #:step-world #:run-world
           #:world-attempt-clock #:world-prng-state #:validate-world
           #:handle-id #:handle-generation #:atom-state #:port-edge
           #:patch-balances #:inventory
           #:begin-tx #:commit-tx #:abort-tx #:transact
           #:tx-flip #:tx-set-bit #:tx-new-atom #:tx-delete-atom
           #:tx-add-edge #:tx-delete-edge))

(in-package #:rhg.engine)

(defconstant +primitive-ports+ 4)
(defconstant +edit-limit+ 32)
(defconstant +patch-cap+ 64)

(defstruct (handle (:constructor make-handle (id generation kind)))
  (id 0 :type fixnum :read-only t)
  (generation 1 :type (integer 1) :read-only t)
  (kind :vertex :type (member :vertex :edge) :read-only t))

(defstruct (vertex (:constructor make-vertex (handle patch state &optional (role 0))))
  (handle nil :type handle :read-only t)
  (patch 0 :type fixnum :read-only t)
  (state 0 :type bit :read-only t)
  (role 0 :type rhg.util:role-code :read-only t))

(defstruct (endpoint (:constructor make-endpoint (vertex port)))
  (vertex nil :type handle :read-only t)
  (port 0 :type (integer 0 3) :read-only t))

(defstruct (hedge (:constructor make-hedge (handle payer endpoints)))
  (handle nil :type handle :read-only t)
  (payer 0 :type fixnum :read-only t)
  (endpoints nil :type list :read-only t))

(defstruct patch
  (matter 0 :type (integer 0))
  (active 0 :type (integer 0))
  (spent 0 :type (integer 0))
  (children 0 :type (integer 0 64)))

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

(defstruct (ledger (:constructor make-ledger (matter tokens)))
  (matter 0 :type (integer 0) :read-only t)
  (tokens 0 :type (integer 0) :read-only t))

(defstruct (world (:constructor %make-world (prng width height patches root ledger)))
  (prng (rhg.util:make-prng 0) :type rhg.util:prng :read-only t)
  (attempt-clock 0 :type rhg.util:u64)
  width height patches root ledger
  scratch)

(defun make-flat-world (&key (width 16) (height 16) (seed 0) reserves)
  "Create a root grid. Each reserve is (row-major patch-id matter active spent)."
  (check-type width (integer 1 256))
  (check-type height (integer 1 256))
  (check-type seed rhg.util:u64)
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
                   (make-ledger matter tokens)))))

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
    (when row (vertex-state row))))

(defun port-edge (world ref port)
  (check-type port (integer 0 3))
  (when (vertex-at world ref)
    (aref (world-ports world) (port-index ref port))))

(defun patch-balances (world index)
  "Return inactive matter, active energy, and spent energy as three values."
  (let ((patch (aref (world-patches world) index)))
    (values (patch-matter patch) (patch-active patch) (patch-spent patch))))

(defun inventory (world)
  "Return live atom and edge counts."
  (flet ((live-count (table)
           (- (length (entity-table-rows table)) (length (entity-table-free table)))))
    (values (live-count (world-vertices world)) (live-count (world-edges world)))))
