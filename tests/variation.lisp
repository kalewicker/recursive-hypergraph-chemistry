(in-package #:rhg.tests)

(defun ribbon-exterior (world ref)
  (rhg.engine::vertex-carrier (rhg.engine::vertex-at world ref)))

(defun retag (world atom role &optional (patch 0))
  (loop for remaining from role downto 1 by 32
        do (assert (eq :commit-ok
                       (rhg.engine:transact world patch
                         (lambda (tx)
                           (dotimes (index (min 32 remaining))
                             (assert (eq :staged (rhg.engine:tx-set-role tx atom 0))))))))))

(defun token-list (world carrier)
  (coerce (rhg.engine:ribbon-bytes world carrier) 'list))

(defun test-f10-self-edit ()
  (let* ((world (rhg.engine:make-flat-world :width 1 :height 1 :seed 17
                                           :reserves '((0 60 90 0))))
         (anchor (fixture-atom world 0 1))
         (neighbor (fixture-atom world 0 0))
         (bytes (rhg.engine::token-vector #x41 #x1F #x24 #x25 #x25 #x11 #x25))
         (self (rhg.engine:install-ribbon world 0 bytes))
         (candidates (list anchor neighbor self)))
    (fixture-bond world 0 (list anchor 0) (list neighbor 0))
    (retag world anchor 5)
    (expect-balances world 0 41 74 16)
    (assert (eq :commit-ok (rhg.engine::ribbon-attempt world 0 self anchor candidates)))
    (assert (= 0 (rhg.engine:atom-state world anchor)))
    (assert (equal '(#x41 #x1F #x24 #x25 #x25 #x51 #x25) (token-list world self)))
    (assert (= 1 (rhg.engine:ribbon-version world self)))
    (assert (eq :commit-ok (rhg.engine::ribbon-attempt world 0 self anchor candidates)))
    (assert (= 1 (rhg.engine:atom-state world anchor)))
    (assert (equalp (rhg.engine:ribbon-bytes world self) bytes))
    (assert (= 2 (rhg.engine:ribbon-version world self)))
    (expect-balances world 0 41 66 24)
    (assert (rhg.engine:validate-world world))))

(defun test-f03-inert-and-reactivation ()
  (let* ((world (rhg.engine:make-flat-world :width 1 :height 1 :reserves '((0 50 100 0))))
         (selector (fixture-atom world 0 0))
         (payload (fixture-atom world 0 1))
         (target (rhg.engine:install-ribbon world 0 (rhg.engine::token-vector #x41 #x10 #x25)))
         (candidates (list selector payload target)))
    (retag world selector 1)
    (assert (rhg.engine::cached-ribbon-program (ribbon-exterior world target)))
    (assert (eq :commit-ok (rhg.engine:transact world 0
                             (lambda (tx) (rhg.engine:tx-edit-data tx target selector payload 0)))))
    (assert (equal '(#x41 0 #x25) (token-list world target)))
    (assert (eq :invalid-carrier (rhg.engine::ribbon-attempt world 0 target selector candidates)))
    (retag world payload #x10)
    (assert (eq :commit-ok (rhg.engine:transact world 0
                             (lambda (tx) (rhg.engine:tx-edit-data tx target selector payload 0)))))
    (assert (eq :commit-ok (rhg.engine::ribbon-attempt world 0 target selector candidates)))
    (assert (= 1 (rhg.engine:atom-state world selector)))
    (assert (= 2 (rhg.engine:ribbon-version world target)))
    (assert (rhg.engine:validate-world world))))

(defun test-insertion-deletion-and-rollback ()
  (let* ((world (rhg.engine:make-flat-world :width 1 :height 1 :reserves '((0 80 120 0))))
         (selector (fixture-atom world 0 0))
         (payload (fixture-atom world 0 1))
         (neighbor (fixture-atom world 0 1))
         (other (fixture-atom world 0 0))
         (target (rhg.engine:install-ribbon world 0 (rhg.engine::token-vector #x41 #x10 #x25)))
         (original (rhg.engine::ribbon-references (ribbon-exterior world target) 1))
         (original-edge (rhg.engine::hedge-handle
                         (rhg.engine::ribbon-edge
                          (rhg.engine::carrier-scope (ribbon-exterior world target)) (second original)))))
    (retag world selector 1)
    (retag world payload #x25)
    (fixture-bond world 0 (list selector 0) (list neighbor 0))
    (fixture-bond world 0 (list selector 1) (list payload 0))
    (let ((before (rhg.engine::snapshot-carrier (ribbon-exterior world target))))
      (assert (eq :blocked-port (rhg.engine:transact world 0
                                  (lambda (tx)
                                    (assert (eq :staged (rhg.engine:tx-edit-data tx target selector payload 0)))
                                    (assert (equal '(#x41 #x10 #x25) (token-list world target)))
                                    (rhg.engine:tx-delete-atom tx selector)))))
      (assert (equal before (rhg.engine::snapshot-carrier (ribbon-exterior world target)))))
    (assert (eq :commit-ok (rhg.engine:transact world 0
                             (lambda (tx) (rhg.engine:tx-edit-data tx target selector payload 0)))))
    (assert (equal '(#x41 #x10 #x65 #x25) (token-list world target)))
    (let* ((carrier (ribbon-exterior world target))
           (refs (rhg.engine::ribbon-references carrier 1)))
      (assert (equal original (list (first refs) (second refs) (fourth refs))))
      (assert (eq original-edge (rhg.engine::hedge-handle
                                (rhg.engine::ribbon-edge (rhg.engine::carrier-scope carrier) (second refs))))))
    ;; Retag the selector to index two and use the projected third edge
    ;; in the same event to choose deletion of the inserted token.
    (assert (eq :commit-ok (rhg.engine:transact world 0
                              (lambda (tx)
                                (assert (eq :staged (rhg.engine:tx-set-role tx selector 0)))
                                (assert (eq :staged (rhg.engine:tx-add-edge tx (list selector 2) (list other 2))))
                                (rhg.engine:tx-edit-data tx target selector payload 0)))))
    (assert (equal original (rhg.engine::ribbon-references (ribbon-exterior world target) 1)))
    (assert (equal '(#x41 #x10 #x25) (token-list world target)))
    (assert (= 2 (rhg.engine:ribbon-version world target)))
    (assert (rhg.engine:validate-world world))))

(defun test-f11b-splice ()
  (loop for count from 1 to 4
        for flag = (if (<= count 2) 0 1)
        do (let* ((world (rhg.engine:make-flat-world :width 1 :height 1 :reserves '((0 100 110 0))))
                  (selector (fixture-atom world 0 0))
                  (source (rhg.engine:install-ribbon
                           world 0 (rhg.engine::token-vector #x01 #x12 #x13 #x14 #x15 #x16)))
                  (target (rhg.engine:install-ribbon
                           world 0 (rhg.engine::token-vector #x41 #x10 #x25)))
                  (self (rhg.engine:install-ribbon
                         world 0 (rhg.engine::token-vector
                                  #x01 #x05 #x45 (logior #x20 (ash flag 6)) #x26 #x27 #x25))))
             (setf (rhg.engine::binding-direction
                    (aref (rhg.engine::carrier-bindings (ribbon-exterior world source)) 1)) :out
                   (rhg.engine::binding-direction
                    (aref (rhg.engine::carrier-bindings (ribbon-exterior world target)) 1)) :in)
             (dotimes (slot (1- count))
               (fixture-bond world 0 (list selector slot) (list (fixture-atom world 0 1) 0)))
             (let ((before (multiple-value-list (rhg.engine:patch-balances world 0))))
               (assert (eq :commit-ok (rhg.engine::ribbon-attempt
                                       world 0 self selector (list selector source target self))))
               (assert (equal (append (list #x41) (subseq '(#x12 #x13 #x14 #x15) 0 count)
                                      (list #x10 #x25))
                              (token-list world target)))
               (assert (= 0 (rhg.engine:ribbon-version world source)))
               (destructuring-bind (m u w) before
                 (let ((cost (+ 3 (* 2 count))))
                   (expect-balances world 0 (- m (* 2 count)) (- u cost) (+ w cost)))))
             (assert (eq :permission-denied
                         (rhg.engine:transact world 0
                           (lambda (tx) (rhg.engine:tx-copy-slice tx target source selector flag)))))
             (assert (rhg.engine:validate-world world)))))

(defun test-edit-budget-and-checkpoint ()
  (let* ((world (rhg.engine:make-flat-world :width 1 :height 1 :reserves '((0 200 240 0))))
         (selector (fixture-atom world 0 0))
         (source (rhg.engine:install-ribbon
                  world 0 (rhg.engine::token-vector #x01 #x12 #x13 #x14 #x15 #x16)))
         (target (rhg.engine:install-ribbon world 0 (rhg.engine::token-vector #x41 #x10 #x25))))
    (dotimes (id 3)
      (fixture-bond world 0 (list selector id) (list (fixture-atom world 0 1) 0)))
    (assert (eq :vm-budget
                (rhg.engine:transact world 0
                  (lambda (tx)
                    (dotimes (i 3)
                      (assert (eq :staged (rhg.engine:tx-copy-slice tx source target selector 1))))
                    (rhg.engine:tx-copy-slice tx source target selector 1)))))
    (assert (= 0 (rhg.engine:ribbon-version world target)))
    (assert (eq :commit-ok (rhg.engine:transact world 0
                             (lambda (tx) (rhg.engine:tx-copy-slice tx source target selector 1)))))
    (uiop:with-temporary-file (:pathname path)
      (rhg.engine:checkpoint-world world path)
      (let ((restored (rhg.engine:restore-world path)))
        (assert (equal (rhg.engine::snapshot-world world) (rhg.engine::snapshot-world restored)))
        (loop repeat 8200 do (assert (equal (event-identity world) (event-identity restored))))
        (assert (equal (rhg.engine::snapshot-world world) (rhg.engine::snapshot-world restored)))
        (assert (rhg.engine:validate-world restored))))))

(defun test-projected-splice-and-cap ()
  (let* ((world (rhg.engine:make-flat-world :width 1 :height 1 :reserves '((0 230 150 0))))
         (selector (fixture-atom world 0 0))
         (payload (fixture-atom world 0 0))
         (target (rhg.engine:install-ribbon world 0 (rhg.engine::token-vector #x41 #x10 #x25)))
         (full (rhg.engine:install-ribbon world 0
                 (make-array 64 :element-type 'rhg.util:u8 :initial-element #x01))))
    (retag world payload #x11)
    (assert (eq :commit-ok (rhg.engine:transact world 0
                             (lambda (tx)
                               (assert (eq :staged (rhg.engine:tx-edit-data tx target selector payload 0)))
                               (rhg.engine:tx-copy-slice tx target target selector 0)))))
    (assert (equal '(#x41 #x11 #x11 #x25) (token-list world target)))
    (assert (= 2 (rhg.engine:ribbon-version world target)))
    (destructuring-bind (m u w) (multiple-value-list (rhg.engine:patch-balances world 0))
      (assert (eq :scope-cap (rhg.engine:transact world 0
                              (lambda (tx) (rhg.engine:tx-copy-slice tx target full selector 0)))))
      (expect-balances world 0 m (1- u) (1+ w)))
    (assert (= 0 (rhg.engine:ribbon-version world full)))
    (assert (rhg.engine:validate-world world))))

(defun test-paid-root-mobility ()
  (let* ((world (rhg.engine:make-flat-world :width 4 :height 1
                                           :reserves '((0 60 80 0) (1 6 20 0) (3 6 20 0))))
         (a (fixture-atom world 0 1))
         (b (fixture-atom world 1 0))
         (carrier (rhg.engine:install-ribbon world 0 (rhg.engine::token-vector #x41 #x63 #x25)))
         (edge (fixture-bond world 1 (list a 0) (list b 0))))
    (assert (= 3 (rhg.engine:active-anchor-count world)))
    (assert (eq :blocked-port
                (rhg.engine::ribbon-attempt world 0 carrier a (list a b carrier))))
    (assert (eq edge (rhg.engine:port-edge world a 0)))
    (assert (= 0 (rhg.engine::vertex-patch (rhg.engine::vertex-at world a))))
    (assert (eq :commit-ok
                (rhg.engine:transact world 0
                  (lambda (tx)
                    (assert (eq :staged (rhg.engine:tx-delete-edge tx a 0)))
                    (rhg.engine:tx-move tx a 1)))))
    (assert (= 3 (rhg.engine::vertex-patch (rhg.engine::vertex-at world a))))
    (expect-balances world 0 51 72 8)
    (expect-balances world 1 5 13 7)
    (expect-balances world 3 6 20 0)
    (assert (= 3 (rhg.engine:active-anchor-count world)))
    (assert (member a (aref (rhg.engine::schedule-candidates (rhg.engine::ensure-schedule world)) 3)))
    (assert (not (member a (aref (rhg.engine::schedule-candidates (rhg.engine::ensure-schedule world)) 1))))
    (assert (eq :permission-denied
                (rhg.engine:transact world 0 (lambda (tx) (rhg.engine:tx-move tx carrier 1 carrier)))))
    (assert (rhg.engine:validate-world world))))

(defun run-variation-tests ()
  (dolist (test '(test-f10-self-edit test-f03-inert-and-reactivation test-insertion-deletion-and-rollback
                 test-f11b-splice test-edit-budget-and-checkpoint test-projected-splice-and-cap
                 test-paid-root-mobility))
    (funcall test)
    (format t "~A passed.~%" test))
  (format t "M3 strict variation and mobility: 7 checks passed.~%"))
