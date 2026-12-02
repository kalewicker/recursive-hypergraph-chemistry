(require :asdf)

(let* ((directory (uiop:pathname-directory-pathname *load-truename*))
       (root (uiop:pathname-parent-directory-pathname directory)))
  (asdf:load-asd (merge-pathnames "rhg.asd" root))
  (asdf:load-system "rhg/probes"))

(defparameter *columns* '(:mode :arm :seed :stimulus :status :stimulus-result :attempts :response
                          :first-response-attempt :reaction-commits :signals :match-checks :vm-instructions))

(defun emit-relay-cell (cell columns &optional (stream *standard-output*))
  (format stream "~{~A~^,~}~%"
          (loop for key in columns for value = (getf cell key)
                collect (typecase value
                          (null "NA")
                          (keyword (string-downcase (symbol-name value)))
                          (integer value))))
  (finish-output stream))

(defun emit-relay-header (columns &optional (stream *standard-output*))
  (format stream "~{~A~^,~}~%" (mapcar (lambda (column)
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

(defun run-native-panel (checkpoint)
  (let ((columns (append *columns* '(:patch :paid-in :paid-out :recycled :local-commits :local-rule-diversity
                                     :opening-active :closing-active :opening-vertices :closing-vertices
                                     :retained-vertices :opening-edges :closing-edges :retained-edges))))
    (emit-relay-header columns)
    (rhg.probes:run-native-relay-panel checkpoint '(118 119 120 121) 12288
                                      (lambda (cell) (emit-relay-cell cell columns)))))

(defun run-work-panel (checkpoint work-path)
  (let* ((work (open work-path :direction :output :if-exists :error))
         (columns (append *columns* '(:opening-matter :opening-active :opening-spent :reference-attempts)))
         (work-columns (append '(:schema :reference-attempts :phase :seed :mode :arm :stimulus :status :rejected
                                 :limit :available :work :expected-rows :rows)
                               (coerce rhg.engine::*work-kinds* 'list)))
         (limits (rhg.probes:make-structure-work-limits :setup 90000 :isolated 110000
                                                       :in-situ 130000 :child-pair 150000)))
    (unwind-protect
         (progn
           (emit-relay-header columns)
           (emit-relay-header work-columns work)
           (dolist (attempts '(262144 8388608))
             (let* ((meter (rhg.probes:measure-production-work checkpoint attempts))
                    (total (rhg.engine:work-meter-total meter))
                    (budget (rhg.probes:make-probe-budget total)))
               (flet ((receipt (row)
                        (emit-relay-cell (list* :schema rhg.engine:+work-schema+ :reference-attempts attempts row)
                                         work-columns work)))
                 (receipt (append (list :phase :production :status :measured :work total)
                                  (rhg.engine:work-counts meter)))
                 (rhg.probes:run-metered-structure-panel
                  checkpoint '(117) limits budget
                  (lambda (row) (emit-relay-cell (list* :reference-attempts attempts row) columns))
                  #'receipt)
                 (receipt (list :phase :settlement :status :remaining
                                :available (rhg.probes:probe-work-remaining budget)))))))
      (close work))))

(destructuring-bind (command checkpoint &optional work-path) (uiop:command-line-arguments)
  (cond ((and (null work-path) (member command '("prepare" "prepare-controls" "prepare-native") :test #'equal))
         (when (probe-file checkpoint) (error "Choose a fresh fixture checkpoint path."))
         (rhg.engine:checkpoint-world
          (rhg.probes:make-f18-fixture :matched-controls (equal command "prepare-controls")
                                      :native-readouts (equal command "prepare-native")) checkpoint))
        ((and (null work-path) (member command '("run" "run-controls") :test #'equal))
         (run-fixture-panel checkpoint (equal command "run-controls")))
        ((and (null work-path) (equal command "run-structure"))
         (run-structure-panel checkpoint))
        ((and (null work-path) (equal command "run-native"))
         (run-native-panel checkpoint))
        ((and work-path (equal command "run-work"))
         (run-work-panel checkpoint work-path))
        (t (error "Use prepare, run, prepare-controls, run-controls, run-structure, prepare-native, or run-native with a fixture checkpoint path, or run-work CHECKPOINT WORK-CSV."))))
