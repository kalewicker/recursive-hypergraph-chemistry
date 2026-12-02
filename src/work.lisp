(in-package #:rhg.engine)

(defconstant +work-schema+ 1)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *work-kinds*
    #(:ticks :schedule :transactions :candidates :predicates :instructions :edits
      :decode :maintenance :state :checkpoint-bytes :readouts)))

(defstruct (work-meter (:constructor make-work-meter (&optional limit)))
  (limit nil :type (or null (integer 0)) :read-only t)
  (total 0 :type (integer 0))
  (counts (make-array (length *work-kinds*) :initial-element 0) :read-only t))

(defvar *work-meter* nil)

(define-condition work-exhausted (error)
  ((kind :initarg :kind :reader work-exhausted-kind)
   (charge :initarg :charge :reader work-exhausted-charge))
  (:report (lambda (condition stream)
             (format stream "Work limit reached before charging ~D for ~A."
                     (work-exhausted-charge condition) (work-exhausted-kind condition)))))

(defun work-counts (meter)
  (loop for kind across *work-kinds* for count across (work-meter-counts meter) append (list kind count)))

(defun call-with-work-meter (meter function)
  "Meter deterministic logical work. A capped world must be discarded if interrupted."
  (let ((*work-meter* meter))
    (funcall function)))

(defun add-work (meter index units)
  (let ((next (+ (work-meter-total meter) units))
        (limit (work-meter-limit meter)))
    (when (and limit (> next limit))
      (error 'work-exhausted :kind (aref *work-kinds* index) :charge units))
    (setf (work-meter-total meter) next)
    (incf (aref (work-meter-counts meter) index) units)))

(defmacro charge-work (kind &optional (units 1))
  (let ((index (position kind *work-kinds*)))
    (unless index (error "Unknown work category ~S." kind))
    `(when *work-meter* (add-work *work-meter* ,index ,units))))

(defun copy-checkpoint-state (form)
  (if *work-meter*
      (labels ((copy-node (node)
                 (if (consp node)
                     (progn (charge-work :state) (cons (copy-node (car node)) (copy-node (cdr node))))
                     node)))
        (copy-node form))
      (copy-tree form)))
