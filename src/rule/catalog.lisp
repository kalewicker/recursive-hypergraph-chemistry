(in-package #:rhg.engine)

(defun token-vector (&rest octets)
  (make-array (length octets) :element-type 'rhg.util:u8 :initial-contents octets))

(defparameter *s1-flip* (token-vector #x01 #x42 #x06 #x25 #x2C #x26 #x2C #x10 #x25))
(defparameter *s2-bond*
  (token-vector #x01 #x03 #x0A #x25 #x2C #x0A #x26 #x2C #x15 #x25 #x2C #x26 #x2C))

(defparameter *b1-catalog*
  (list (cons :s1-flip *s1-flip*)
        (cons :s2-bond *s2-bond*)
        (cons :s3-break (token-vector #x01 #x03 #x06 #x25 #x2C #x26 #x2C #x4B #x25 #x16 #x25 #x2C))
        (cons :s4-xfer (token-vector #x01 #x04 #x06 #x25 #x2C #x26 #x2C #x4B #x25 #x19 #x26 #x2C))
        (cons :s5-encap (token-vector #x01 #x03 #x06 #x25 #x2C #x26 #x2C #x1B #x25 #x26 #x2D))
        (cons :s6-release (token-vector #x01 #x47 #x25 #x2C #x0C #x25 #x1C #x25))
        (cons :s7-mutate (token-vector #x01 #x45 #x03 #x1F #x26 #x25 #x27))
        (cons :s8-splice (token-vector #x01 #x05 #x45 #x20 #x26 #x27 #x25))
        (cons :s9-retag (token-vector #x01 #x42 #x06 #x25 #x2C #x26 #x2C #x12 #x25))))

(defparameter *composition-set* (token-vector #x41 #x51 #x25))
(defparameter *composition-flip-retag* (token-vector #x41 #x4B #x25 #x10 #x25 #x12 #x25))

(defparameter *composition-pattern*
  (token-vector #x01 #x05 #x05 #x06 #x24 #x2C #x26 #x2C
                #x06 #x24 #x2D #x27 #x2C #x4C #x25))
(defparameter *composition-caller*
  (concatenate '(vector rhg.util:u8) *composition-pattern*
               (token-vector #x21 #x26 #x25 #x21 #x27 #x25)))
(defparameter *composition-expanded*
  (concatenate '(vector rhg.util:u8) *composition-pattern*
               (token-vector #x51 #x25 #x10 #x25 #x12 #x25)))
