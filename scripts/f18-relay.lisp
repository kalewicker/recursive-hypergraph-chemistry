(require :asdf)

(let* ((directory (uiop:pathname-directory-pathname *load-truename*))
       (root (uiop:pathname-parent-directory-pathname directory)))
  (asdf:load-asd (merge-pathnames "rhg.asd" root))
  (asdf:load-system "rhg/probes"))

(defparameter *columns* '(:mode :arm :seed :stimulus :status :stimulus-result :attempts :response
                          :first-response-attempt :reaction-commits :signals :match-checks :vm-instructions))

(defun emit-relay-cell (cell columns)
  (format t "~{~A~^,~}~%"
          (loop for key in columns for value = (getf cell key)
                collect (typecase value
                          (null "NA")
                          (keyword (string-downcase (symbol-name value)))
                          (integer value))))
  (finish-output))

(defun run-fixture-panel (checkpoint controls)
  (let* ((source (rhg.engine:restore-world checkpoint))
         (columns (if controls
                      (append *columns* '(:ablated-slot :ablated-generation))
                      *columns*))
         (spec (if controls (rhg.probes:f18-control-spec source) (rhg.probes:f18-spec source))))
    (format t "~{~A~^,~}~%" (mapcar (lambda (column)
                                     (substitute #\_ #\- (string-downcase (symbol-name column))))
                                   columns))
    (flet ((emit (cell) (emit-relay-cell cell columns)))
      (if controls
          (rhg.probes:run-relay-panel checkpoint spec '(109 110 111 112) 49152 #'emit
                                     :arms rhg.probes::*extended-relay-arms*)
          (rhg.probes:run-relay-panel checkpoint spec '(105 106 107 108) 12288 #'emit)))))

(destructuring-bind (command checkpoint) (uiop:command-line-arguments)
  (cond ((member command '("prepare" "prepare-controls") :test #'equal)
         (when (probe-file checkpoint) (error "Choose a fresh fixture checkpoint path."))
         (rhg.engine:checkpoint-world
          (rhg.probes:make-f18-fixture :matched-controls (equal command "prepare-controls")) checkpoint))
        ((member command '("run" "run-controls") :test #'equal)
         (run-fixture-panel checkpoint (equal command "run-controls")))
        (t (error "Use prepare, run, prepare-controls, or run-controls with a fixture checkpoint path."))))
