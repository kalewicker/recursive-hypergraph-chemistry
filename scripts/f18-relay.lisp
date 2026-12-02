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

(defun emit-relay-header (columns)
  (format t "~{~A~^,~}~%" (mapcar (lambda (column)
                                     (substitute #\_ #\- (string-downcase (symbol-name column))))
                                   columns)))

(defun run-fixture-panel (checkpoint controls)
  (let* ((source (rhg.engine:restore-world checkpoint))
         (columns (if controls
                      (append *columns* '(:ablated-slot :ablated-generation))
                      *columns*))
         (spec (if controls (rhg.probes:f18-control-spec source) (rhg.probes:f18-spec source))))
    (emit-relay-header columns)
    (flet ((emit (cell) (emit-relay-cell cell columns)))
      (if controls
          (rhg.probes:run-relay-panel checkpoint spec '(109 110 111 112) 49152 #'emit
                                     :arms rhg.probes::*extended-relay-arms*)
          (rhg.probes:run-relay-panel checkpoint spec '(105 106 107 108) 12288 #'emit)))))

(defun run-structure-panel (checkpoint)
  (let ((spec (rhg.probes:f18-control-spec (rhg.engine:restore-world checkpoint)))
        (columns (append *columns* '(:opening-matter :opening-active :opening-spent))))
    (emit-relay-header columns)
    (rhg.probes:run-relay-structure-panel checkpoint spec '(113 114 115 116) 32768
                                           (lambda (cell) (emit-relay-cell cell columns)))))

(destructuring-bind (command checkpoint) (uiop:command-line-arguments)
  (cond ((member command '("prepare" "prepare-controls") :test #'equal)
         (when (probe-file checkpoint) (error "Choose a fresh fixture checkpoint path."))
         (rhg.engine:checkpoint-world
          (rhg.probes:make-f18-fixture :matched-controls (equal command "prepare-controls")) checkpoint))
        ((member command '("run" "run-controls") :test #'equal)
         (run-fixture-panel checkpoint (equal command "run-controls")))
        ((equal command "run-structure")
         (run-structure-panel checkpoint))
        (t (error "Use prepare, run, prepare-controls, run-controls, or run-structure with a fixture checkpoint path."))))
