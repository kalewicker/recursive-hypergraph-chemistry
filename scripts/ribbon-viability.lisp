(require :asdf)

(let* ((directory (uiop:pathname-directory-pathname *load-truename*))
       (root (uiop:pathname-parent-directory-pathname directory)))
  (asdf:load-asd (merge-pathnames "rhg.asd" root))
  (asdf:load-system "rhg/engine"))

(defun catalog-entry (name)
  (cdr (assoc name rhg.engine::*b1-catalog*)))

(defun calibrated-atom (world role bit)
  (let (atom)
    (assert (eq :commit-ok
                (rhg.engine:transact world 0
                  (lambda (tx)
                    (multiple-value-bind (status ref) (rhg.engine:tx-new-atom tx bit)
                      (assert (eq status :staged))
                      (setf atom ref)
                      (dotimes (i role)
                        (assert (eq :staged (rhg.engine:tx-set-role tx atom 0)))))))))
    atom))

(defun carrier-row (world ref)
  (rhg.engine::vertex-carrier (rhg.engine::vertex-at world ref)))

(defun mark-code-direction (world ref direction)
  (setf (rhg.engine::binding-direction (aref (rhg.engine::carrier-bindings (carrier-row world ref)) 1))
        direction))

(defun assay-cell (operator destination role degree)
  (let* ((world (rhg.engine:make-flat-world :width 1 :height 1 :reserves '((0 140 140 0))))
         (selector (calibrated-atom world role 0))
         (self (rhg.engine:install-ribbon world 0 (catalog-entry operator)))
         (target (rhg.engine:install-ribbon world 0 (catalog-entry destination)))
         (participant (ecase operator
                        (:s7-mutate (calibrated-atom world 16 1))
                        (:s8-splice
                         (let ((donor (rhg.engine:install-ribbon world 0 (catalog-entry :s1-flip))))
                           (mark-code-direction world donor :out)
                           (mark-code-direction world target :in)
                           donor)))))
    (dotimes (port degree)
      (let ((support (calibrated-atom world 0 0)))
        (assert (eq :commit-ok (rhg.engine:transact world 0
                                 (lambda (tx) (rhg.engine:tx-add-edge tx (list selector port)
                                                                     (list support 0))))))))
    (let* ((result (rhg.engine::ribbon-attempt world 0 self selector (list selector self target participant)))
           (commit (eq result :commit-ok))
           (changed (and commit (not (equalp (rhg.engine:ribbon-bytes world target)
                                             (catalog-entry destination)))))
           (carrier (carrier-row world target)))
      (assert (= (if commit 1 0) (rhg.engine:world-ribbon-origin-count world :endogenous)))
      (rhg.engine:validate-world world)
      (values commit changed
              (and changed (rhg.engine::cached-ribbon-program carrier :strict))
              (and changed (rhg.engine::cached-ribbon-program carrier :forgiving))))))

(defun run-f23 ()
  (format t "operator,assigned,committed,changed,strict,forgiving~%")
  (dolist (operator '(:s7-mutate :s8-splice))
    (let ((counts (make-array 5 :initial-element 0)))
      (dolist (destination '(:s1-flip :s2-bond :s3-break :s7-mutate :s8-splice :s9-retag))
        (dotimes (role 8)
          (dotimes (degree 4)
            (let ((results (multiple-value-list (assay-cell operator destination role degree))))
              (incf (aref counts 0))
              (loop for result in results for index from 1
                    when result do (incf (aref counts index)))))))
      (format t "~(~A~),~{~D~^,~}~%" operator (coerce counts 'list)))))

(defun run-t1 ()
  (format t "arm,seed,attempts,shells,decodable,commits,endogenous_edits~%")
  (dolist (arm '(:strict-editable :forgiving-editable :strict-frozen :b0))
    (dolist (seed '(101 102 103 104))
      (let* ((world (rhg.engine::make-e02-smoke-world
                     seed :b1 (not (eq arm :b0)) :editable-ribbons (not (eq arm :strict-frozen))
                          :decoder-mode (if (eq arm :forgiving-editable) :forgiving :strict)))
             (attempt-limit 65536))
        (loop for limit from 16384 to attempt-limit by 16384
              do (rhg.engine:run-world world limit)
                 (rhg.engine:validate-world world)
                 (assert (= limit (reduce #'+ (rhg.engine:world-outcomes world) :key #'cdr))))
        (let ((commits (or (cdr (assoc :commit-ok (rhg.engine:world-outcomes world))) 0))
              (edits (rhg.engine:world-ribbon-origin-count world :endogenous))
              (decodable
                (loop for row across (rhg.engine::entity-table-rows (rhg.engine::world-vertices world))
                      for carrier = (and row (rhg.engine::vertex-carrier row))
                      count (and carrier (rhg.engine::cached-ribbon-program
                                          carrier (rhg.engine:world-decoder-mode world))))))
          (when (eq arm :b0) (assert (zerop commits)))
          (when (member arm '(:strict-frozen :b0)) (assert (zerop edits)))
          (format t "~(~A~),~D,~D,~D,~D,~D,~D~%" arm seed attempt-limit
                  (nth-value 2 (rhg.engine:physical-inventory world)) decodable commits edits))))))

(let ((arguments (uiop:command-line-arguments)))
  (cond ((equal arguments '("f23")) (run-f23))
        ((equal arguments '("t1")) (run-t1))
        (t (error "Expected exactly one argument, f23 or t1."))))
