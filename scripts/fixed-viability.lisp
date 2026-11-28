(require :asdf)

(let* ((directory (uiop:pathname-directory-pathname *load-truename*))
       (root (uiop:pathname-parent-directory-pathname directory)))
  (asdf:load-asd (merge-pathnames "rhg.asd" root))
  (asdf:load-system "rhg/engine"))

(defun run-cell (arm seed)
  (let* ((empty-p (eq arm :empty))
         (world (if empty-p
                    (rhg.engine:make-flat-world :seed seed)
                    (rhg.engine::make-e01-smoke-world
                     seed :fixed-ribbons (not (eq arm :b0)) :upkeep (not (eq arm :no-upkeep))
                          :sources (if (eq arm :uniform) :uniform :heterogeneous)))))
    (loop for epoch from 0 to (if empty-p 4 8)
          do (rhg.engine:run-world world (* 16384 epoch))
             (rhg.engine:validate-world world)
             (let* ((outcomes (rhg.engine:world-outcomes world))
                    (state (multiple-value-list (rhg.engine:physical-inventory world)))
                    (maintenance (rhg.engine:world-maintenance world))
                    (commits (or (cdr (assoc :commit-ok outcomes)) 0))
                    (no-energy (or (cdr (assoc :no-energy outcomes)) 0)))
               (assert (= (* 16384 epoch) (reduce #'+ outcomes :key #'cdr)))
               (when (member arm '(:empty :b0)) (assert (zerop commits)))
               (format t "~(~A~),~D,~D,~D,~{~D,~}~D,~D,~D,~{~D~^,~}~%"
                       arm seed (* 16384 epoch) epoch state
                       (rhg.engine:active-anchor-count world) commits no-energy
                       (mapcar #'cdr maintenance))))))

(format t "arm,seed,attempts,epoch,atoms,edges,shells,bindings,active_anchors,commits,no_energy,payments,misses,root_edges_lost,ribbon_links_lost,bindings_lost,shells_lost,peak_patch_overflow~%")
(dolist (arm '(:empty :fixed :no-upkeep :b0 :uniform))
  (dolist (seed '(101 102 103 104))
    (run-cell arm seed)))
