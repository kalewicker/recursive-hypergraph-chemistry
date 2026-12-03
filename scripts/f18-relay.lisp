(require :asdf)

(let* ((directory (uiop:pathname-directory-pathname *load-truename*))
       (root (uiop:pathname-parent-directory-pathname directory))
       (*standard-output* *error-output*))
  (asdf:load-asd (merge-pathnames "rhg.asd" root))
  (asdf:load-system "rhg/probes")
  (asdf:load-system "rhg/observer"))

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

(defun relay-column-names (columns)
  (mapcar (lambda (column)
            (substitute #\_ #\- (string-downcase (symbol-name column))))
          columns))

(defun emit-relay-header (columns &optional (stream *standard-output*))
  (format stream "~{~A~^,~}~%" (relay-column-names columns)))

(defun relay-csv-choice (text choices)
  (or (find text choices :key #'symbol-name :test #'string-equal)
      (error "Unexpected relay CSV value ~S." text)))

(defun relay-csv-integer (text)
  (unless (string= text "NA") (parse-integer text)))

(defun read-relay-response-rows (pathname)
  (with-open-file (stream pathname)
    (flet ((fields (line) (uiop:split-string line :separator '(#\,))))
      (let ((header (read-line stream nil)))
        (unless (and header (equal (fields header) (relay-column-names *columns*)))
          (error "Expected the CSV header from f18-relay.lisp run.")))
      (loop for line = (read-line stream nil) while line
            for values = (fields line)
            collect (progn
                      (unless (= (length values) (length *columns*))
                        (error "Incomplete relay CSV row ~S." line))
                      (destructuring-bind (mode arm seed stimulus status payment attempts response latency
                                           &rest counters) values
                        (declare (ignore counters))
                        (list :mode (relay-csv-choice mode '(:isolated :in-situ))
                              :arm (relay-csv-choice arm '(:intact :partitioned :sham))
                              :seed (parse-integer seed)
                              :stimulus (relay-csv-choice stimulus '(:none :pulse))
                              :status (relay-csv-choice status
                                                       '(:complete :target-lost :stimulus-rejected :failed :unstarted))
                              :stimulus-result (cond ((string= payment "NA") nil)
                                                     ((string= payment "commit-ok") :commit-ok)
                                                     (t payment))
                              :attempts (relay-csv-integer attempts)
                              :response (relay-csv-integer response)
                              :first-response-attempt (relay-csv-integer latency))))))))

(defun classify-relay-response (pathname discovery confirmation horizon)
  (flet ((parse-seeds (text)
           (mapcar #'parse-integer (uiop:split-string text :separator '(#\,)))))
    (let ((report (rhg.observer:score-relay-response (read-relay-response-rows pathname)
                                                     (parse-seeds discovery) (parse-seeds confirmation)
                                                     (parse-integer horizon))))
      (with-standard-io-syntax
        (write report :pretty nil)
        (terpri)))))

(defun read-relay-record (path)
  (with-open-file (stream path)
    (with-standard-io-syntax
      (let ((*read-eval* nil) (*readtable* (copy-readtable nil)) (eof (gensym)))
        (set-macro-character #\# (lambda (input char)
                                    (declare (ignore input char))
                                    (error "Dispatch syntax is outside the relay record format.")))
        (let ((record (read stream nil eof)))
          (unless (and (consp record) (eq (read stream nil eof) eof))
            (error "Expected one relay record in ~A." path))
          record)))))

(defun classify-relay-retention (pathname)
  (let* ((source (truename pathname))
         (directory (uiop:pathname-directory-pathname source))
         (manifest (read-relay-record source))
         (report (rhg.observer:score-relay-retention
                  manifest (lambda (panel)
                             (read-relay-response-rows (merge-pathnames panel directory)))
                  :read-evidence (lambda (panel) (read-relay-record (merge-pathnames panel directory)))
                  :audit-loss (lambda (checkpoint start end)
                                (rhg.probes:audit-relay-loss (merge-pathnames checkpoint directory) start end)))))
    (with-standard-io-syntax
      (write report :pretty nil)
      (terpri))))

(defun collect-relay-evidence (checkpoint destination seed-option)
  (let ((seeds (mapcar #'parse-integer (uiop:split-string seed-option :separator '(#\,))))
        (spec (rhg.probes:f18-spec (rhg.engine:restore-world checkpoint)))
        (provenance nil)
        (rows nil))
    (rhg.probes:run-relay-panel checkpoint spec seeds (* 2 3 2 (rhg.probes::relay-spec-attempts spec) (length seeds))
                              (lambda (row) (push row rows))
                              :emit-provenance (lambda (record) (setf provenance record)))
    (with-open-file (stream destination :direction :output :if-exists :error)
      (with-standard-io-syntax
        (write (list :type :relay-panel :schema 1 :provenance provenance :rows (nreverse rows))
               :stream stream :pretty nil)
        (terpri stream)))))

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

(destructuring-bind (command pathname &rest options) (uiop:command-line-arguments)
  (cond ((and (null options) (member command '("prepare" "prepare-controls" "prepare-native") :test #'equal))
         (when (probe-file pathname) (error "Choose a fresh fixture checkpoint path."))
         (rhg.engine:checkpoint-world
          (rhg.probes:make-f18-fixture :matched-controls (equal command "prepare-controls")
                                      :native-readouts (equal command "prepare-native")) pathname))
        ((and (null options) (member command '("run" "run-controls") :test #'equal))
         (run-fixture-panel pathname (equal command "run-controls")))
        ((and (null options) (equal command "run-structure"))
         (run-structure-panel pathname))
        ((and (null options) (equal command "run-native"))
         (run-native-panel pathname))
        ((and (= (length options) 1) (equal command "run-work"))
         (run-work-panel pathname (first options)))
        ((and (= (length options) 3) (equal command "classify-response"))
         (apply #'classify-relay-response pathname options))
        ((and (null options) (equal command "classify-retention"))
         (classify-relay-retention pathname))
        ((and (= (length options) 2) (equal command "collect-evidence"))
         (apply #'collect-relay-evidence pathname options))
        (t (error "Use prepare, run, prepare-controls, run-controls, run-structure, prepare-native, or run-native with CHECKPOINT.~%Other commands are run-work CHECKPOINT WORK-CSV, classify-response PANEL-CSV DISCOVERY-SEEDS CONFIRMATION-SEEDS ATTEMPTS, classify-retention MANIFEST, and collect-evidence CHECKPOINT OUTPUT SEEDS."))))
