(require :asdf)

(let* ((directory (uiop:pathname-directory-pathname *load-truename*))
       (root (uiop:pathname-parent-directory-pathname directory)))
  (asdf:load-asd (merge-pathnames "rhg.asd" root))
  (asdf:load-system "rhg/probes"))

(defparameter *columns* '(:mode :arm :seed :stimulus :status :stimulus-result :attempts :response
                          :first-response-attempt :reaction-commits :signals :match-checks :vm-instructions))

(defun emit-relay-cell (cell)
  (format t "~{~A~^,~}~%"
          (loop for key in *columns* for value = (getf cell key)
                collect (typecase value
                          (null "NA")
                          (keyword (string-downcase (symbol-name value)))
                          (integer value))))
  (finish-output))

(destructuring-bind (command checkpoint) (uiop:command-line-arguments)
  (cond ((equal command "prepare")
         (when (probe-file checkpoint) (error "Choose a fresh fixture checkpoint path."))
         (rhg.engine:checkpoint-world (rhg.probes:make-f18-fixture) checkpoint))
        ((equal command "run")
         (let ((spec (rhg.probes:f18-spec (rhg.engine:restore-world checkpoint))))
           (format t "~{~A~^,~}~%" (mapcar (lambda (column)
                                            (substitute #\_ #\- (string-downcase (symbol-name column))))
                                          *columns*))
           (rhg.probes:run-relay-panel checkpoint spec '(105 106 107 108) 12288 #'emit-relay-cell)))
        (t (error "Use prepare or run with a fixture checkpoint path."))))
