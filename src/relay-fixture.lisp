(in-package #:rhg.probes)

(defun fixture-edit (world path operation &optional (payer 0))
  (let ((changed nil))
    (unless (eq :commit-ok
                (rhg.engine:transact world payer
                  (lambda (tx)
                    (multiple-value-bind (status result) (funcall operation tx)
                      (unless (eq status :staged) (error "Relay fixture edit failed: ~S." status))
                      (setf changed result)))
                  :scope-path path))
      (error "The relay fixture could not commit an initializer edit."))
    changed))

(defun fixture-wrap (world a b port)
  (fixture-edit world nil (lambda (tx) (rhg.engine:tx-encap2 tx a b port 1))))

(defun relay-bytes (anchor-kind input-port output-port)
  ;; Guard on V1 type and a one-bit marker. Send before clearing the input,
  ;; so a shell with an arriving interior marker forwards along its exterior edge.
  (rhg.engine::token-vector #x41 #x47 #x25 (+ #x2C input-port) anchor-kind #x25
                            #x57 #x25 (+ #x2C output-port) #x18 #x25 (+ #x2C input-port)))

(defun f18-spec (world)
  "Resolve the fixture's nominated shell and its first (nested) resident."
  (let* ((outer (find-if (lambda (ref) (zerop (rhg.engine::vertex-patch (rhg.engine::vertex-at world ref))))
                         (rhg.engine:scope-children world nil)))
         (inner (rhg.engine:scope-binding world (list outer) 0)))
    (make-relay-spec :candidate (list (rhg.engine::ref-identity outer))
                     :cut-path (list (rhg.engine::ref-identity inner))
                     :attempts 256)))

(defun make-f18-fixture ()
  "Author a two-level relay through paid graph edits, with unrelated native activity."
  (let* ((world (rhg.engine:make-flat-world
                 :width 4 :height 1 :hierarchy t :interfaces t :interior-contacts 8
                 :reserves '((0 220 2300 0) (2 60 1000 0))))
         (receiver (fixture-edit world nil (lambda (tx) (rhg.engine:tx-new-atom tx 0))))
         (sibling (fixture-edit world nil (lambda (tx) (rhg.engine:tx-new-atom tx 0))))
         (inner-rule (rhg.engine:install-ribbon world 0 (relay-bytes #x4C 1 2)))
         (bridge (rhg.engine:install-ribbon world 0 (relay-bytes #x0C 1 1)))
         (input-rule (rhg.engine:install-ribbon world 0 (relay-bytes #x0C 0 0)))
         (output-rule (rhg.engine:install-ribbon world 0 (relay-bytes #x4C 1 2)))
         (inner (fixture-wrap world receiver inner-rule 1))
         (inside (rhg.engine:scope-binding world (list inner) 0)))
    (fixture-edit world (list inner) (lambda (tx) (rhg.engine:tx-bind tx 1 inside 2 0)))
    (fixture-edit world (list inner) (lambda (tx) (rhg.engine:tx-bind tx 2 inside 3 0)))
    (let* ((cluster (fixture-wrap world inner sibling 0))
           (cluster-path (list cluster))
           (pair (fixture-wrap world bridge output-rule 0))
           (aux (fixture-wrap world pair input-rule 0)))
      (destructuring-bind (local-inner local-sibling) (rhg.engine:scope-children world cluster-path)
        (fixture-edit world cluster-path
                      (lambda (tx) (rhg.engine:tx-add-edge tx (list local-inner 1) (list local-sibling 1))))
        (fixture-edit world cluster-path (lambda (tx) (rhg.engine:tx-bind tx 1 local-sibling 2 0))))
      (let* ((outer (fixture-wrap world cluster aux 0))
             (outer-path (list outer)))
        (destructuring-bind (local-cluster local-aux) (rhg.engine:scope-children world outer-path)
          (fixture-edit world outer-path (lambda (tx) (rhg.engine:tx-bind tx 1 local-cluster 1 0)))
          (fixture-edit world outer-path (lambda (tx) (rhg.engine:tx-bind tx 3 local-aux 0 0)))
          (fixture-edit world outer-path (lambda (tx) (rhg.engine:tx-release tx local-cluster 0)))
          (fixture-edit world outer-path (lambda (tx) (rhg.engine:tx-release tx local-aux 0)))
          (let ((local-pair (rhg.engine:scope-binding world outer-path 3)))
            (fixture-edit world outer-path (lambda (tx) (rhg.engine:tx-release tx local-pair 0)))))
        (let ((local-inner (rhg.engine:scope-binding world outer-path 0)))
          (dotimes (i 24)
            (fixture-edit world nil (lambda (tx) (rhg.engine:tx-transfer tx outer 0 :energy 1))))
          (dotimes (i 12)
            (fixture-edit world outer-path (lambda (tx) (rhg.engine:tx-transfer tx local-inner 0 :energy 1)))))))
    (fixture-edit world nil (lambda (tx) (rhg.engine:tx-new-atom tx 0)) 2)
    (rhg.engine:install-ribbon world 2 (rhg.engine::token-vector #x41 #x4C #x25 #x10 #x25))
    (rhg.engine:validate-world world)
    world))
