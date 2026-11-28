(in-package #:rhg.tests)

(defun test-physical-ribbon ()
  (let* ((world (rhg.engine:make-flat-world :width 4 :height 1
                  :reserves '((0 50 100 0) (1 2 10 0) (2 1 5 0))))
         (a (fixture-atom world 0 0))
         (neighbor (fixture-atom world 1 1))
         (remote (fixture-atom world 2 1))
         (bytes (rhg.engine::token-vector #x41 #x0C #x25 #x10 #x25))
         (carrier (rhg.engine:install-ribbon world 0 bytes :endowment 3 :code-port nil)))
    ;; This prefix's guard requires a composite, so only the shell anchor
    ;; passes matching. FLIP must then reject that shell at the VM boundary.
    (assert (equalp bytes (rhg.engine:ribbon-bytes world carrier)))
    (setf (aref bytes 0) 0)
    (assert (= #x41 (aref (rhg.engine:ribbon-bytes world carrier) 0)))
    (assert (equal '(8 4 1 1) (multiple-value-list (rhg.engine:physical-inventory world))))
    (assert (= 3 (rhg.engine:active-anchor-count world)))
    (assert (null (rhg.engine:atom-state world carrier)))
    (dotimes (i 8)
      (multiple-value-bind (status anchor self) (rhg.engine:step-world world)
        (assert (eq self carrier))
        (assert (member anchor (list a neighbor carrier)))
        (assert (eq status (if (eq anchor carrier) :permission-denied :no-match)))))
    (assert (= 1 (rhg.engine:atom-state world remote)))
    (assert (rhg.engine:validate-world world))))

(defun test-invalid-ribbons ()
  (dolist (tokens '((#x01 #x10 #x25)            ; ROOT forbids zero patterns
                    (#x41 #x10 #x26)            ; unbound V2
                    (#x41 #x10)                 ; truncated
                    (#x41 #x10 #x25 #x01)      ; duplicate ROOT
                    (#x41 #x10 #x25 #x0B #x25) ; guard after action
                    (#x41 #x21 #x24 #x25)))    ; calls belong to M5
    (let ((world (rhg.engine:make-flat-world :width 1 :height 1 :reserves '((0 32 4 0)))))
      (rhg.engine:install-ribbon world 0 (apply #'rhg.engine::token-vector tokens))
      (assert (eq :invalid-carrier (rhg.engine:step-world world)))
      (assert (= 3 (nth-value 1 (rhg.engine:patch-balances world 0))))
      (assert (rhg.engine:validate-world world)))))

(defun test-exhaustive-matcher ()
  (let* ((world (rhg.engine:make-flat-world :width 1 :height 1 :reserves '((0 140 150 0))))
         (a (fixture-atom world 0 0))
         (b (fixture-atom world 0 1))
         (c (fixture-atom world 0 1))
         (d (fixture-atom world 0 0))
         (ordinary (list a b c d))
         (flip (rhg.engine:install-ribbon world 0 rhg.engine::*s1-flip*))
         (bond (rhg.engine:install-ribbon world 0 rhg.engine::*s2-bond*))
         (ternary (rhg.engine:install-ribbon
                   world 0 (rhg.engine::token-vector
                            #x01 #x03 #x03 #x46 #x25 #x2D #x26 #x2D #x27 #x2D #x10 #x25)))
         (candidates (append ordinary (list flip bond ternary))))
    (fixture-bond world 0 (list a 0) (list b 0))
    (fixture-bond world 0 (list b 1) (list c 1) (list d 1))
    (labels ((program (self)
               (rhg.engine::cached-ribbon-program (rhg.engine::vertex-carrier (rhg.engine::vertex-at world self))))
             (actual (self anchor &optional (fuel 256))
               (rhg.engine::collect-matches world 0 (program self) self anchor candidates :fuel fuel)))
      ;; Enumerate all ordered choices with an oracle based on the supplied
      ;; topology and named predicates. No production predicate is reused.
      (dolist (anchor ordinary)
        (assert (equal (mapcar (lambda (r) (aref r 2)) (actual flip anchor))
                       (if (eq anchor a) (list b) nil)))
        (assert (equal (mapcar (lambda (r) (aref r 2)) (actual bond anchor))
                       (when (member anchor (list c d)) (remove anchor (list c d)))))
        (assert (equal (mapcar (lambda (r) (list (aref r 2) (aref r 3))) (actual ternary anchor))
                       (loop for first in ordinary append
                             (loop for second in ordinary
                                   when (and (member anchor (list b c d))
                                             (member first (list b c d))
                                             (member second (list b c d))
                                             (not (eq first second))
                                             (not (eq first anchor))
                                             (not (eq second anchor)))
                                     collect (list first second))))))
      (assert (eq :match-budget (nth-value 1 (actual flip a 1))))
      (assert (eq :no-match (nth-value 1 (actual flip c))))
      (assert (eq :matched (nth-value 1 (actual flip a)))))
    (assert (rhg.engine:validate-world world))))

(defun test-ribbon-actions ()
  (let* ((world (rhg.engine:make-flat-world :width 1 :height 1 :reserves '((0 80 40 0))))
         (a (fixture-atom world 0 0))
         (b (fixture-atom world 0 1))
         (carrier (rhg.engine:install-ribbon world 0 rhg.engine::*s1-flip*)))
    (fixture-bond world 0 (list a 0) (list b 0))
    (assert (eq :commit-ok (rhg.engine::ribbon-attempt world 0 carrier a (list a b carrier))))
    (assert (= 1 (rhg.engine:atom-state world a)))
    (expect-balances world 0 57 28 12)
    (assert (rhg.engine:validate-world world)))
  (let* ((world (rhg.engine:make-flat-world :width 1 :height 1 :reserves '((0 60 20 0))))
         (a (fixture-atom world 0 1))
         ;; Allocate V2, attach it to the anchor, clear its bit, remove the
         ;; edge via its other endpoint, and delete the staged V2.
         (carrier (rhg.engine:install-ribbon
                   world 0 (rhg.engine::token-vector
                            #x41 #x53 #x15 #x25 #x2C #x26 #x2C #x11 #x26
                            #x16 #x25 #x2C #x14 #x26))))
    (assert (eq :commit-ok (rhg.engine::ribbon-attempt world 0 carrier a (list a carrier))))
    (assert (equal '(2 0) (multiple-value-list (rhg.engine:inventory world))))
    (assert (null (rhg.engine:port-edge world a 0)))
    (expect-balances world 0 29 8 12)
    (assert (rhg.engine:validate-world world))))

(defun test-fast-resources ()
  (let ((world (rhg.engine:make-flat-world :width 4 :height 1
                 :reserves '((0 0 0 160)))))
    (setf (rhg.engine::patch-source-rate (aref (rhg.engine::world-patches world) 1)) 16)
    (rhg.engine:run-world world 4095)
    (assert (= 16 (nth-value 4 (rhg.engine:step-world world))))
    (assert (= 1 (rhg.engine:world-fast-epoch world)))
    (expect-balances world 0 0 0 96)
    (expect-balances world 1 0 16 16)
    (expect-balances world 2 0 0 0)
    (expect-balances world 3 0 0 32)
    (assert (rhg.engine:validate-world world)))
  (let* ((world (rhg.engine:make-flat-world :width 1 :height 1 :reserves '((0 30 8 0))))
         (pools (loop repeat 9
                      for ref = (rhg.engine:install-ribbon world 0 (rhg.engine::token-vector #x01)
                                                         :code-port nil)
                      collect (rhg.engine::carrier-pool
                               (rhg.engine::vertex-carrier (rhg.engine::vertex-at world ref))))))
    ;; Isolate the epoch because attempts would spend the opening 8 U.
    (setf (rhg.engine::world-fast-epoch world) 1)
    (rhg.engine::run-fast-resource-epoch world)
    (assert (equal '(1 1 1 1 1 1 1 1 0) (mapcar #'rhg.engine::patch-active pools)))
    (expect-balances world 0 3 0 0)
    (assert (rhg.engine:validate-world world))))

(defun event-identity (world)
  (multiple-value-bind (status anchor self) (rhg.engine:step-world world)
    (list status (and anchor (rhg.engine:handle-id anchor)) (and self (rhg.engine:handle-id self)))))

(defun test-f14-fixed-replay ()
  (let* ((config (rhg.config:read-config (asdf:system-relative-pathname "rhg" "configs/E01.sexp")))
         (world (rhg.engine:make-world config)))
    (assert (equal '(344 144 8 16) (multiple-value-list (rhg.engine:physical-inventory world))))
    (assert (= 200 (rhg.engine:active-anchor-count world)))
    (rhg.engine:run-world world 3968)
    (uiop:with-temporary-file (:pathname path)
      (rhg.engine:checkpoint-world world path)
      (let ((restored (rhg.engine:restore-world path)))
        (assert (equal (rhg.engine::snapshot-world world) (rhg.engine::snapshot-world restored)))
        (dotimes (i 256)
          (assert (equal (event-identity world) (event-identity restored))))
        (assert (equal (rhg.engine::snapshot-world world) (rhg.engine::snapshot-world restored)))
        (uiop:with-temporary-file (:pathname reference)
          (rhg.engine:checkpoint-world world reference)
          (uiop:with-temporary-file (:pathname other)
            (rhg.engine:checkpoint-world restored other)
            (assert (string= (uiop:read-file-string reference) (uiop:read-file-string other)))))
        (let ((bytes (uiop:read-file-string path)))
          (with-open-file (out path :direction :output :if-exists :supersede)
            (write-string bytes out)
            (write-string " :extra" out))
          (assert (handler-case (progn (rhg.engine:restore-world path) nil)
                    (error () t))))))))

(defun run-m2-tests ()
  (dolist (test '(test-physical-ribbon test-invalid-ribbons test-exhaustive-matcher
                 test-ribbon-actions test-fast-resources test-f14-fixed-replay))
    (funcall test)
    (format t "~A passed.~%" test))
  (format t "M2 fixed-rule slice: 6 checks passed.~%"))
