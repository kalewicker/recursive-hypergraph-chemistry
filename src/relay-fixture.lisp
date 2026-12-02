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
  (loop for ref in (rhg.engine:scope-children world nil)
        for row = (rhg.engine::vertex-at world ref)
        for inner = (and (zerop (rhg.engine::vertex-patch row)) (rhg.engine::vertex-carrier row)
                         (rhg.engine:scope-binding world (list ref) 0))
        when (and inner (rhg.engine::owner-at-path world (list ref inner)))
          do (return (make-relay-spec :candidate (list (rhg.engine::ref-identity ref))
                                     :cut-path (list (rhg.engine::ref-identity inner))
                                     :attempts 256))
        finally (error "Expected the authored relay shell in patch zero.")))

(defun f18-control-spec (world)
  (let* ((spec (f18-spec world))
         (shells (append (relay-spec-candidate spec) (relay-spec-cut-path spec)))
         (path (resolve-path world shells))
         (scope (rhg.engine::scope-at-path world path))
         (expected (relay-bytes #x4C 1 2))
         (matches
           (loop for ref in (rhg.engine:scope-children world path)
                 for row = (rhg.engine::scope-vertex scope ref)
                 for body = (rhg.engine::vertex-carrier row)
                 when (and body (equalp expected (rhg.engine::walk-ribbon body))) collect ref)))
    (unless (= 1 (length matches)) (error "The fixture needs exactly one nominated inner relay ribbon."))
    (setf (relay-spec-ablation-path spec) (append (relay-spec-cut-path spec)
                                                 (list (rhg.engine::ref-identity (first matches))))
          (relay-spec-attempts spec) 512)
    spec))

(defun fixture-inner-shell (world receiver inner-rule matched-controls)
  (if (not matched-controls)
      (fixture-wrap world receiver inner-rule 1)
      (let* ((peer-a (rhg.engine:install-ribbon world 0 (relay-bytes #x4C 0 2)))
             (peer-b (rhg.engine:install-ribbon world 0 (relay-bytes #x4C 3 2)))
             (pair (fixture-wrap world peer-a peer-b 0))
             (rule-pack (fixture-wrap world pair inner-rule 0))
             (inner (fixture-wrap world receiver rule-pack 1))
             (path (list inner))
             (local-package (second (rhg.engine:scope-children world path))))
        ;; Reuse the temporary binding to track the pair across release.
        (fixture-edit world path (lambda (tx) (rhg.engine:tx-bind tx 7 local-package 0 0)))
        (fixture-edit world path (lambda (tx) (rhg.engine:tx-release tx local-package 0)))
        (let ((local-pair (rhg.engine:scope-binding world path 7)))
          (fixture-edit world path (lambda (tx) (rhg.engine:tx-release tx local-pair 0))))
        (fixture-edit world path (lambda (tx) (rhg.engine:tx-unbind tx 7)))
        inner)))

(defun make-f18-fixture (&key matched-controls native-readouts)
  "Author a two-level relay through paid graph edits, with unrelated native activity."
  (let* ((world (rhg.engine:make-flat-world
                 :width 4 :height 1 :hierarchy t :interfaces t :interior-contacts 8
                 :reserves (append (list (list 0 (+ (if matched-controls 300 220) (if native-readouts 40 0))
                                               2300 0)
                                         '(2 60 1000 0))
                                   (when native-readouts (list '(1 16 40 0))))))
         (receiver (fixture-edit world nil (lambda (tx) (rhg.engine:tx-new-atom tx 0))))
         (sibling (fixture-edit world nil (lambda (tx) (rhg.engine:tx-new-atom tx 0))))
         (inner-rule (rhg.engine:install-ribbon world 0 (relay-bytes #x4C 1 2)))
         (bridge (rhg.engine:install-ribbon world 0 (relay-bytes #x0C 1 1)))
         (input-rule (rhg.engine:install-ribbon world 0 (relay-bytes #x0C 0 0)))
         (output-rule (rhg.engine:install-ribbon
                       world 0 (if native-readouts
                                   (rhg.engine::token-vector #x41 #x47 #x25 #x2D #x4C #x25
                                                             #x19 #x25 #x2E #x57 #x25 #x2E #x18 #x25 #x2D)
                                   (relay-bytes #x4C 1 2))))
         (inner (fixture-inner-shell world receiver inner-rule matched-controls))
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
    (when native-readouts
      (let* ((outer (first (resolve-path world (relay-spec-candidate (f18-spec world)))))
             (neighbor (fixture-edit world nil (lambda (tx) (rhg.engine:tx-new-atom tx 0)) 1)))
        (fixture-edit world nil (lambda (tx) (rhg.engine:tx-add-edge tx (list outer 1) (list neighbor 0))))
        ;; Once the output arrives, the exterior reaction removes the neighboring edge and clears the mailbox.
        (rhg.engine:install-ribbon world 0
          (rhg.engine::token-vector #x41 #x47 #x25 #x2D #x0C #x25 #x4A #x25 #x2D
                                    #x16 #x25 #x2D #x18 #x25 #x2D))))
    (rhg.engine:validate-world world)
    world))
