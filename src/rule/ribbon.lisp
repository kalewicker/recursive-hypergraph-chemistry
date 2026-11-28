(in-package #:rhg.engine)

(defun insert-row (table kind constructor)
  (let* ((id (vector-pop (entity-table-free table)))
         (generation (1+ (aref (entity-table-generations table) id)))
         (ref (make-handle id generation kind)))
    (setf (aref (entity-table-generations table) id) generation
          (aref (entity-table-rows table) id) (funcall constructor ref))
    ref))

(defun make-empty-ribbon-scope ()
  (make-root-scope (make-entity-table +patch-cap+)
                   (make-entity-table (1- +patch-cap+))
                   (make-array (* +primitive-ports+ +patch-cap+) :initial-element nil)))

(defun token-byte (row)
  (logior (ash (vertex-state row) 6) (vertex-role row)))

(defun token-vertex (handle byte)
  (make-vertex handle 0 (ldb (byte 1 6) byte) (logand byte #x3F)))

(defun ribbon-port (scope ref slot)
  (aref (scope-ports scope) (port-index ref slot)))

(defun (setf ribbon-port) (edge scope ref slot)
  (setf (aref (scope-ports scope) (port-index ref slot)) edge))

(defun ribbon-edge (scope from)
  (let ((ref (ribbon-port scope from 1)))
    (when ref (row-at (scope-edges scope) (handle-id ref)))))

(defun ribbon-next (scope from)
  (let ((edge (ribbon-edge scope from)))
    (when edge (endpoint-vertex (second (hedge-endpoints edge))))))

(defun ribbon-link (ref from to)
  (make-hedge ref 0 (list (make-endpoint from 1) (make-endpoint to 0))))

(defun connect-ribbon-link (scope from to)
  (let ((ref (insert-row (scope-edges scope) :edge
              (lambda (handle) (ribbon-link handle from to)))))
    (setf (ribbon-port scope from 1) ref
          (ribbon-port scope to 0) ref)))

(defun make-ribbon-scope (bytes)
  (let* ((scope (make-empty-ribbon-scope))
         (previous nil))
    (loop for byte across bytes
          for ref = (insert-row (scope-vertices scope) :vertex
                     (lambda (handle) (token-vertex handle byte)))
          do (when previous (connect-ribbon-link scope previous ref))
             (setf previous ref))
    scope))

(defun build-ribbon-carrier (bytes code-port pool)
  (let* ((scope (make-ribbon-scope bytes))
         (head (vertex-handle (row-at (scope-vertices scope) 0))))
    (make-carrier scope
                  (vector (make-binding (make-endpoint head 0) :in)
                          (and code-port (make-binding (make-endpoint head 2) :both)))
                  pool)))

(defun install-ribbon (world patch-id bytes &key (endowment 0) (code-port t))
  "Install a supplied physical carrier during initialization."
  (check-type endowment (integer 0))
  (check-type bytes (vector (unsigned-byte 8)))
  (unless (and (zerop (world-attempt-clock world))
               (not (and (world-scratch world) (tx-overlay-ticket (world-scratch world)))))
    (error "Fixed carriers can only be installed in a quiescent initializer."))
  (unless (and (patch-valid-p world patch-id) (<= 1 (length bytes) +patch-cap+)
               (every (lambda (token) (< token 128)) bytes))
    (error "Invalid fixed ribbon or patch."))
  (let* ((patch (aref (world-patches world) patch-id))
         ;; N atoms + N-1 links + 1 shell + 1 or 2 bindings.
         (mass (+ (* 2 (length bytes)) (if code-port 2 1))))
    (unless (and (>= (patch-matter patch) mass)
                 (>= (patch-active patch) endowment)
                 (< (patch-children patch) +patch-cap+))
      (error "The patch cannot supply the fixed carrier."))
    (let* ((carrier (build-ribbon-carrier bytes code-port (make-patch :active endowment)))
           (ref (insert-row (world-vertices world) :vertex
                  (lambda (handle) (make-vertex handle patch-id 0 0 carrier)))))
      (decf (patch-matter patch) mass)
      (decf (patch-active patch) endowment)
      (incf (patch-children patch))
      (setf (world-schedule world) nil)
      ref)))

(defun ribbon-references (carrier port)
  "Follow an intact chain from the selected binding."
  (let* ((scope (carrier-scope carrier))
         (binding (aref (carrier-bindings carrier) port))
         (size (table-live-count (scope-vertices scope))))
    (when (and binding (= (1- size) (table-live-count (scope-edges scope))))
      (let ((refs (loop repeat size
                        for ref = (endpoint-vertex (binding-target binding)) then (ribbon-next scope ref)
                        while ref collect ref)))
        (when (and (= (length refs) size) (not (ribbon-next scope (car (last refs)))))
          refs)))))

(defun walk-ribbon (carrier &optional (port 0))
  (let ((refs (ribbon-references carrier port))
        (vertices (scope-vertices (carrier-scope carrier))))
    (when refs
      (map '(vector rhg.util:u8)
           (lambda (ref) (token-byte (row-at vertices (handle-id ref))))
           refs))))

(defun walk-ribbon-prefix (carrier)
  (let* ((binding (aref (carrier-bindings carrier) 0))
         (scope (carrier-scope carrier))
         (vertices (scope-vertices scope))
         (seen (make-array +patch-cap+ :element-type 'bit :initial-element 0)))
    (when binding
      (coerce (loop repeat +patch-cap+
                    for ref = (endpoint-vertex (binding-target binding)) then (ribbon-next scope ref)
                    while (and ref (zerop (aref seen (handle-id ref))))
                    do (setf (aref seen (handle-id ref)) 1)
                    collect (token-byte (row-at vertices (handle-id ref))))
              '(vector rhg.util:u8)))))

(defun ribbon-bytes (world ref)
  "Read a fresh byte vector from a live carrier's intact physical chain."
  (let* ((row (vertex-at world ref))
         (carrier (and row (vertex-carrier row))))
    (when carrier (or (walk-ribbon carrier) (walk-ribbon carrier 1)))))

(defun ribbon-version (world ref)
  (let* ((row (vertex-at world ref))
         (carrier (and row (vertex-carrier row))))
    (when carrier (carrier-version carrier))))

(defun executable-carrier-p (carrier)
  (and carrier (let ((exec (aref (carrier-bindings carrier) 0)))
                 (and exec (member (binding-direction exec) '(:in :both))))))

(defun validate-carrier (carrier)
  (let* ((scope (carrier-scope carrier))
         (vertices (scope-vertices scope))
         (edges (scope-edges scope))
         (bindings (carrier-bindings carrier))
         (pool (carrier-pool carrier))
         (count (table-live-count vertices))
         (visited 0)
         (bound-head nil))
    (validate-entity-table vertices :vertex #'vertex-handle)
    (validate-entity-table edges :edge #'hedge-handle)
    (assert (<= 1 count +patch-cap+))
    (assert (< (upkeep-record-misses carrier) 4))
    (loop for edge across (entity-table-rows edges)
          when edge
            do (destructuring-bind (from to) (hedge-endpoints edge)
                 (assert (= 1 (endpoint-port from)))
                 (assert (zerop (endpoint-port to)))
                 (dolist (end (list from to))
                   (let* ((ref (endpoint-vertex end))
                          (row (row-at vertices (handle-id ref))))
                     (assert (and row (eq ref (vertex-handle row))))
                     (assert (eq (hedge-handle edge) (ribbon-port scope ref (endpoint-port end))))))
                 (assert (zerop (hedge-payer edge)))
                 (assert (< (upkeep-record-misses edge) 4))))
    (loop for ref across (scope-ports scope) for index from 0
          when ref
            do (multiple-value-bind (id port) (floor index +primitive-ports+)
                 (let ((row (row-at vertices id)) (edge (row-at edges (handle-id ref))))
                   (assert (and row edge (eq ref (hedge-handle edge)) (< port 2)))
                   (let ((end (nth (- 1 port) (hedge-endpoints edge))))
                     (assert (eq (vertex-handle row) (endpoint-vertex end)))))))
    (loop for row across (entity-table-rows vertices)
          when row
            do (assert (and (not (vertex-carrier row)) (zerop (vertex-patch row))))
               (let ((ref (vertex-handle row)))
                 (unless (ribbon-port scope ref 0)
                   (loop for next = ref then (ribbon-next scope next)
                         while next do (incf visited)))))
    (assert (= visited count))
    (loop for binding across bindings for out from 0
          when binding
            do (let* ((target (binding-target binding))
                      (ref (endpoint-vertex target))
                      (row (row-at vertices (handle-id ref))))
                 (assert (and row (eq ref (vertex-handle row)) (null (ribbon-port scope ref 0))))
                 (assert (or (null bound-head) (eq ref bound-head)))
                 (setf bound-head ref)
                 (assert (< (upkeep-record-misses binding) 4))
                 (assert (member (binding-direction binding) (if (zerop out) '(:in :both) '(:in :out :both))))
                 (assert (= (endpoint-port target) (* 2 out)))))
    (assert (every (lambda (quantity) (typep quantity '(integer 0)))
                   (list (patch-matter pool) (patch-active pool) (patch-spent pool))))
    (assert (zerop (patch-children pool)))
    (assert (zerop (patch-source-rate pool)))
    (values (+ 1 (count-if #'identity bindings) count
               (table-live-count edges) (patch-matter pool))
            (+ (patch-active pool) (patch-spent pool)))))
