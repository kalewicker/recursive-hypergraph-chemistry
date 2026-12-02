(in-package #:rhg.tests)

(defun lineage-dependency-p (event writer kind record)
  (find-if (lambda (dependency)
             (and (= writer (getf dependency :event))
                  (eq kind (getf dependency :kind))
                  (equal record (getf dependency :record))))
           (getf event :dependencies)))

(defun test-lineage-generator ()
  (multiple-value-bind (world selector make-generator new-action seed latent destination)
      (generator-version-fixture)
    (let* ((streamed nil)
           (recorder
             (rhg.engine:call-with-lineage
              world
              (lambda ()
                (assert (eq :commit-ok (rhg.engine::ribbon-attempt
                                        world 0 seed selector (list selector latent make-generator))))
                (assert (eq :commit-ok (rhg.engine::ribbon-attempt
                                        world 0 latent selector (list selector destination new-action))))
                (assert (eq :stale-handle
                            (rhg.engine:transact world 0
                              (lambda (tx)
                                (assert (eq :staged (rhg.engine:tx-copy-slice
                                                      tx seed destination selector 0)))
                                (rhg.engine:tx-flip tx nil)))))
                (assert (eq :commit-ok (rhg.engine::ribbon-attempt
                                        world 0 destination selector (list selector)))))
              :window 1
              :emit (lambda (event)
                      (push (copy-tree event) streamed)
                      (setf (car (getf event :actor)) :mutated)))))
      (assert (= 3 (rhg.engine:lineage-count recorder)))
      (destructuring-bind (third second first) streamed
        (assert (equal '(1 2 3) (mapcar (lambda (event) (getf event :id)) (reverse streamed))))
        (assert (null (getf first :dependencies)))
        (assert (lineage-dependency-p second 1 :ribbon (getf second :actor)))
        (assert (lineage-dependency-p third 2 :ribbon (getf third :actor)))
        (assert (lineage-dependency-p third 2 :vertex (rhg.engine::ref-identity destination)))
        (assert (eq :edit-data (getf (first (getf second :structural-ancestry)) :operation)))
        (assert (null (getf third :structural-ancestry)))
        (assert (equal (list third) (rhg.engine:lineage-events recorder)))
        (setf (car (getf (first (rhg.engine:lineage-events recorder)) :actor)) :mutated)
        (assert (equal (list third) (rhg.engine:lineage-events recorder))))
      (assert (rhg.engine:validate-world world)))))

(defun test-lineage-effects-and-generations ()
  (let* ((world (rhg.engine:make-flat-world :width 1 :height 1 :reserves '((0 12 60 0))))
         (old (fixture-atom world 0 0))
         (partner (fixture-atom world 0 0))
         (new nil)
         (recorder
           (rhg.engine:call-with-lineage
            world
            (lambda ()
              (assert (eq :commit-ok (rhg.engine:transact world 0
                                       (lambda (tx) (rhg.engine:tx-delete-atom tx old)))))
              (setf new (fixture-atom world 0 0))
              (fixture-bond world 0 (list new 0) (list partner 0))))))
    (assert (= (rhg.engine:handle-id new) (rhg.engine:handle-id old)))
    (assert (> (rhg.engine:handle-generation new) (rhg.engine:handle-generation old)))
    (destructuring-bind (delete create bond) (rhg.engine:lineage-events recorder)
      (assert (null (getf delete :dependencies)))
      (assert (null (getf create :dependencies)))
      (assert (lineage-dependency-p bond 2 :vertex (rhg.engine::ref-identity new)))
      (let ((effect (first (getf bond :edge-effects))))
        (assert (null (getf effect :before)))
        (assert (equal (list (list (rhg.engine::ref-identity new) 0)
                             (list (rhg.engine::ref-identity partner) 0))
                       (getf (getf effect :after) :endpoints))))
      (assert (equal '(:matter -1 :active -4 :spent 4) (getf bond :staged-pool-delta))))
    (assert (rhg.engine:validate-world world))))

(defun test-lineage-replay ()
  (let* ((config (rhg.config:read-config (asdf:system-relative-pathname "rhg" "configs/E03.sexp")))
         (reference (rhg.engine:make-world config))
         (traced (rhg.engine:make-world config))
         (replayed (rhg.engine:make-world config))
         (limit 16384)
         (expected-id 1)
         (linked 0)
         (recorder
           (rhg.engine:call-with-lineage
            traced (lambda () (rhg.engine:run-world traced limit))
            :emit (lambda (event)
                    (assert (= expected-id (getf event :id)))
                    (dolist (dependency (getf event :dependencies))
                      (assert (< 0 (getf dependency :event) expected-id))
                      (incf linked))
                    (incf expected-id)))))
    (rhg.engine:run-world reference limit)
    (let ((second (rhg.engine:call-with-lineage
                   replayed (lambda () (rhg.engine:run-world replayed limit)))))
      (assert (equal (rhg.engine:lineage-events recorder) (rhg.engine:lineage-events second))))
    (assert (= (1- expected-id) (rhg.engine:lineage-count recorder)
               (cdr (assoc :commit-ok (rhg.engine:world-outcomes reference)))))
    (assert (plusp linked))
    (assert (equal (rhg.engine::snapshot-world traced) (rhg.engine::snapshot-world reference)))
    (assert (equal (rhg.engine::snapshot-world traced) (rhg.engine::snapshot-world replayed)))))

(define-condition lineage-test-sink-failure (error) ())

(defun test-lineage-sink-failure ()
  (let* ((config (rhg.config:read-config (asdf:system-relative-pathname "rhg" "configs/E03.sexp")))
         (reference (rhg.engine:make-world config))
         (traced (rhg.engine:make-world config))
         (failure-at nil))
    (handler-case
        (rhg.engine:call-with-lineage
         traced (lambda () (rhg.engine:run-world traced 4096))
         :window 0
         :emit (lambda (event)
                 (setf failure-at (getf event :attempt))
                 (error 'lineage-test-sink-failure)))
      (lineage-test-sink-failure ()))
    (assert failure-at)
    (assert (= failure-at (rhg.engine:world-attempt-clock traced)))
    (rhg.engine:run-world reference failure-at)
    (assert (equal (rhg.engine::snapshot-world traced) (rhg.engine::snapshot-world reference)))
    (rhg.engine:run-world reference 4096)
    (rhg.engine:run-world traced 4096)
    (assert (equal (rhg.engine::snapshot-world traced) (rhg.engine::snapshot-world reference)))))

(defun run-lineage-tests ()
  (dolist (test '(test-lineage-generator test-lineage-effects-and-generations
                 test-lineage-replay test-lineage-sink-failure))
    (funcall test)
    (format t "~A passed.~%" test))
  (format t "M7 transaction lineage: 4 checks passed.~%"))
