(in-package #:rhg.experiments)

(defconstant +report-schema+ 1)

(defun report-field (value)
  (etypecase value
    (null "NA")
    (string value)
    (pathname (namestring value))
    (symbol (string-downcase (symbol-name value)))
    (integer (format nil "~D" value))
    (real (format nil "~,9F" (float value 1d0)))))

(defun write-csv-row (stream cells)
  (loop for value in cells for first = t then nil
        for field = (report-field value)
        do (unless first (write-char #\, stream))
           (if (find-if (lambda (ch) (find ch '(#\, #\" #\Return #\Newline))) field)
               (progn
                 (write-char #\" stream)
                 (loop for ch across field
                       do (when (char= ch #\") (write-char ch stream))
                          (write-char ch stream))
                 (write-char #\" stream))
               (write-string field stream)))
  (write-char #\Return stream)
  (write-char #\Newline stream))

(defun csv-header (key)
  (substitute #\_ #\- (string-downcase (symbol-name key))))

(defun write-table (directory name columns write-rows)
  (with-open-file (stream (merge-pathnames name directory)
                          :direction :output :if-exists :error :external-format :utf-8)
    (write-csv-row stream (mapcar #'csv-header columns))
    (funcall write-rows stream)))

(defun record-columns (record keys)
  (mapcar (lambda (key) (getf record key)) keys))

(defun each-sample (runs write-row)
  (loop for run in runs for id from 1
        do (loop with previous = nil for sample in (report-input-samples run)
                 do (funcall write-row id sample previous)
                    (setf previous sample))))

(defun terminal-sample (run)
  (car (last (report-input-samples run))))

(defun printable-record (form)
  (with-standard-io-syntax (write-to-string form :pretty nil)))

(defun write-runs-table (directory runs)
  (write-table directory "runs.csv"
               '(:report-schema :run-id :source :source-kind :experiment :seed :status :planned-attempts
                 :first-sample :last-sample :samples :commits :discarded-tail :manifest-sexp)
    (lambda (stream)
      (loop for run in runs for id from 1
            for terminal = (terminal-sample run)
            do (write-csv-row stream
                 (list +report-schema+ id (report-input-source run) (report-input-kind run)
                       (report-input-experiment run) (report-input-seed run) (report-input-status run)
                       (report-input-limit run) (getf (first (report-input-samples run)) :attempt)
                       (getf terminal :attempt) (length (report-input-samples run)) (getf terminal :commits)
                       (if (report-input-discarded-tail run) "yes" "no")
                       (when (report-input-manifest run) (printable-record (report-input-manifest run)))))))))

(defun write-metrics-table (directory runs)
  (let ((keys '(:fast-epoch :decoder-mode :primitives :shells :edges :bindings :physical-mass
                :ordinary-vertices :largest-component :largest-component-fraction :mean-incidence-degree
                :occupied-ports :available-ports :occupied-port-fraction :exposed-port-fraction
                :distinct-signatures :rule-entropy-bits :ribbon-candidates :strict-valid :forgiving-valid
                :valid-ribbons :inert-ribbons :motif-runs :motif-run-fraction :new-motifs :new-signatures
                :validated-transitions :functional-depth :behavioral-retention)))
    (write-table directory "metrics.csv" (append '(:run-id :attempt) keys '(:regimes :motifs :edge-arities))
      (lambda (stream)
        (each-sample runs
          (lambda (id sample previous)
            (declare (ignore previous))
            (write-csv-row stream
              (append (list id (getf sample :attempt)) (record-columns sample keys)
                      (list (format nil "~{~(~A~)~^ ~}" (getf sample :regimes))
                            (printable-record (getf sample :motifs))
                            (printable-record (getf sample :edge-arities)))))))))))

(defun write-outcomes-table (directory runs)
  (write-table directory "outcomes.csv" '(:run-id :attempt :outcome :cumulative-count :interval-count)
    (lambda (stream)
      (each-sample runs
        (lambda (id sample previous)
          (dolist (outcome (getf sample :outcomes))
            (write-csv-row stream
              (list id (getf sample :attempt) (car outcome) (cdr outcome)
                    (when previous
                      (- (cdr outcome) (or (cdr (assoc (car outcome) (getf previous :outcomes))) 0)))))))))))

(defun write-hierarchy-table (directory runs)
  (write-table directory "hierarchy.csv"
               '(:run-id :attempt :measure :count :median :p90 :max :mass-weighted-depth :unary-fraction)
    (lambda (stream)
      (each-sample runs
        (lambda (id sample previous)
          (declare (ignore previous))
          (dolist (measure '(:physical-depth :ribbon-layout-depth :ordinary-branching))
            (write-csv-row stream
              (append (list id (getf sample :attempt) measure)
                      (record-columns (getf sample measure) '(:count :median :p90 :max))
                      (list (when (eq measure :physical-depth) (getf sample :mass-weighted-depth))
                            (when (eq measure :ordinary-branching) (getf sample :unary-fraction)))))))))))

(defun write-resources-table (directory runs)
  (write-table directory "resources.csv"
               '(:run-id :attempt :pool-kind :patch-id :scope-path :inactive-matter :active-energy
                 :spent-energy :total-energy :physical-mass :total-matter :children :source-rate)
    (lambda (stream)
      (each-sample runs
        (lambda (id sample previous)
          (declare (ignore previous))
          (let ((attempt (getf sample :attempt)))
            (write-csv-row stream
              (append (list id attempt :world nil nil)
                      (record-columns sample '(:inactive-matter :active-energy :spent-energy :total-energy
                                               :physical-mass :total-matter))
                      '(nil nil)))
            (dolist (kind '(:patch :scope))
              (dolist (entry (getf sample (if (eq kind :patch) :patch-resources :scope-resources)))
                (destructuring-bind (key matter active spent children source-rate) entry
                  (write-csv-row stream
                    (list id attempt kind (when (eq kind :patch) key)
                          (when (eq kind :scope) (format nil "~{~{~D@~D~}~^/~}" key))
                          matter active spent (+ active spent) nil nil
                          (when (eq kind :patch) children) source-rate)))))))))))

(defun write-signatures-table (directory runs)
  (write-table directory "rule-signatures.csv" '(:run-id :attempt :fnv1a64 :canonical-bytes-hex :count)
    (lambda (stream)
      (each-sample runs
        (lambda (id sample previous)
          (declare (ignore previous))
          (dolist (entry (getf sample :rule-signatures))
            (write-csv-row stream
              (list id (getf sample :attempt) (format nil "~16,'0X" (caar entry))
                    (format nil "~{~2,'0X~}" (cdar entry)) (cdr entry)))))))))

(defun write-performance-table (directory runs)
  (let ((keys '(:active-anchors :anchor-population :active-anchor-fraction :commits :interval-attempts
                :interval-commits :recycled-energy))
        (traffic '(:signals :paid-active :paid-matter :seeped-active :vented-spent)))
    (write-table directory "performance.csv"
                 (append '(:run-id :attempt :active-anchor-count) (rest keys) traffic '(:wall-seconds :allocation-bytes))
      (lambda (stream)
        (each-sample runs
          (lambda (id sample previous)
            (declare (ignore previous))
            (write-csv-row stream
              (append (list id (getf sample :attempt)) (record-columns sample keys)
                      (record-columns (getf sample :boundary-traffic) traffic) '(nil nil)))))))))

(defun write-summary (directory runs)
  (with-open-file (stream (merge-pathnames "summary.md" directory)
                          :direction :output :if-exists :error :external-format :utf-8)
    (format stream "# Stage 1 run report~%~%Report schema ~D. ~D inputs, ~D complete, ~D failed, ~D incomplete, and ~D unverified.~%~%"
            +report-schema+ (length runs)
            (count :complete runs :key #'report-input-status)
            (count :failed runs :key #'report-input-status)
            (count :incomplete runs :key #'report-input-status)
            (count :unverified runs :key #'report-input-status))
    (format stream "| Run | Experiment | Seed | Status | Planned attempts | Last sample | Samples | Commits |~%")
    (format stream "| ---: | --- | ---: | --- | ---: | ---: | ---: | ---: |~%")
    (loop for run in runs for id from 1 for terminal = (terminal-sample run)
          do (format stream "| ~{~A~^ | ~} |~%"
                     (mapcar #'report-field
                       (list id (report-input-experiment run) (report-input-seed run) (report-input-status run)
                             (report-input-limit run) (getf terminal :attempt) (length (report-input-samples run))
                             (getf terminal :commits)))))
    (format stream "~%[Runs](runs.csv) · [Metrics](metrics.csv) · [Outcomes](outcomes.csv) · [Hierarchy](hierarchy.csv) · [Resources](resources.csv) · [Rule signatures](rule-signatures.csv) · [Performance](performance.csv)~%~%")
    (format stream "Unmeasured values use `NA`. Standalone sample streams have unverified status and unknown run metadata. Functional and retention measurements require probe evidence.~%")))

(defun write-telemetry-report (sources output)
  "Export recorded runs and standalone sample streams in the order supplied."
  (unless sources (error "Supply at least one report input."))
  (let ((seen (make-hash-table :test #'equal))
        (runs nil))
    (dolist (source sources)
      (destructuring-bind (kind path) source
        (let ((identity (truename (if (eq kind :run) (uiop:ensure-directory-pathname path) path))))
          (when (gethash identity seen) (error "Duplicate report input: ~A" path))
          (setf (gethash identity seen) t))
        (push (ecase kind (:run (read-recorded-run path)) (:samples (read-legacy-samples path))) runs)))
    (setf runs (nreverse runs))
    (let ((directory (new-directory output)))
      (write-runs-table directory runs)
      (write-metrics-table directory runs)
      (write-outcomes-table directory runs)
      (write-hierarchy-table directory runs)
      (write-resources-table directory runs)
      (write-signatures-table directory runs)
      (write-performance-table directory runs)
      (write-summary directory runs)
      directory)))
