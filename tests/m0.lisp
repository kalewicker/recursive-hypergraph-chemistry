(defpackage #:rhg.tests
  (:use #:cl)
  (:export #:run-tests))

(in-package #:rhg.tests)

(defun test-prng-vectors ()
  (dolist (vector '((0 #xE220A8397B1DCDAF #x6E789E6AA1B965F4 #x06C45D188009454F
                       #xF88BB8A8724C81EC #x1B39896A51A8749B)
                    (#xFFFFFFFFFFFFFFFF #xE4D971771B652C20 #xE99FF867DBF682C9
                     #x382FF84CB27281E9 #x6D1DB36CCBA982D2 #xB4A0472E578069AE)))
    (destructuring-bind (seed &rest outputs) vector
      (let ((rng (rhg.util:make-prng seed)))
        (dolist (expected outputs)
          (let ((actual (rhg.util:splitmix64-next rng)))
            (assert (= actual expected) () "SplitMix64 vector mismatch."))))))
  (let ((rng (rhg.util:make-prng 0)))
    ;; This bound rejects almost half the raw draws. The fourth sample
    ;; follows multiple rejected draws, so the vector tests stream advancement.
    (dolist (expected '(#x6220A8397B1DCDAE #x788BB8A8724C81EB
                        #x4584133AC916AB3B #x73B8488C368CB0A5))
      (let ((actual (rhg.util:rng-below rng #x8000000000000001)))
        (assert (= actual expected) () "Bounded SplitMix64 vector mismatch."))))
  (assert (zerop (rhg.util:rng-below (rhg.util:make-prng 101) 1)))
  (assert (= #xD1024A5FAD64D717 (rhg.util:derive-seed 100 1))))

(defun test-hash-vectors ()
  (let ((bytes (make-array 7 :element-type 'rhg.util:u8
                           :initial-contents '(0 104 101 108 108 111 0))))
    (assert (= #xCBF29CE484222325 (rhg.util:fnv1a-64-bytes bytes 0 0)))
    (assert (= #xA430D84680AABD0B (rhg.util:fnv1a-64-bytes bytes 1 6)))))

(defun test-prng-allocation ()
  (declare (optimize (speed 3) (safety 1)))
  (let* ((rng (rhg.util:make-prng 0))
         (last 0)
         (before (sb-ext:get-bytes-consed)))
    (declare (type rhg.util:u64 last))
    (dotimes (i 1000000)
      (setf last (rhg.util:splitmix64-next rng)))
    (let ((bytes (- (sb-ext:get-bytes-consed) before)))
      (assert (= last #x1DCE9B7929C530F1))
      (assert (= (rhg.util:prng-state rng) #xFD1EB68E4BD76F40))
      (assert (zerop bytes) () "SplitMix64 allocated ~D bytes in 1,000,000 draws." bytes)
      (format t "SplitMix64: ~D bytes consed in 1,000,000 draws.~%" bytes))))

(defun test-config-errors ()
  (dolist (manifest '(""
                      "(:schema 2"
                      "(:schema 2 . :broken)"
                      "#1=(:schema 2 . #1#)"
                      "(:schema 2 :schema 2)"
                      "(:unknown 0)"
                      "(:schema 2)"
                      "(:atoms 1)"
                      "(:seed -1)"
                      "(:max-attempts 18446744073709551616)"
                      "(:schema 2) (:schema 2)"
                      "#.(error \"Reader evaluation was enabled.\")"))
    (uiop:with-temporary-file (:stream stream :pathname path)
      (write-line manifest stream)
      :close-stream
      (assert (handler-case (progn (rhg.config:read-config path) nil)
                (rhg.config:config-error () t))
              () "Expected a manifest validation error for ~S." manifest))))

(defun test-f00 ()
  (let* ((path (asdf:system-relative-pathname "rhg" "configs/E00.sexp"))
         (config (rhg.config:read-config path))
         (world (rhg.engine:make-world config)))
    (assert (= (rhg.config:config-seed config) 101))
    (assert (= (rhg.config:config-max-attempts config) 100))
    (assert (zerop (rhg.engine:world-attempt-clock world)))
    (dotimes (i (rhg.config:config-max-attempts config))
      (let ((result (rhg.engine:step-world world)))
        (assert (eq result :empty-active-world)))
      (assert (= (rhg.engine:world-attempt-clock world) (1+ i)))
      (assert (= (rhg.engine:world-prng-state world) 101)))
    (assert (= 100 (rhg.engine:run-world world 100)))
    (assert (= 101 (rhg.engine:run-world world 101)))))

(defun run-tests ()
  (let ((tests '(test-prng-vectors test-hash-vectors test-prng-allocation
                 test-config-errors test-f00)))
    (dolist (test tests)
      (funcall test)
      (format t "~A passed.~%" test))
    (format t "M0: ~D checks passed.~%" (length tests))))
