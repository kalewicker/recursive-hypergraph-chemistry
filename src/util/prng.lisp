;;;; src/util/prng.lisp
(defpackage #:rhg.util
  (:use #:cl)
  (:export #:u64 #:u32 #:u8 #:role-code #:slot-index #:entity-id #:+no-id+
           #:prng #:make-prng #:prng-state #:copy-prng
           #:splitmix64-next #:rng-below #:derive-seed #:fnv1a-64-bytes))

(in-package #:rhg.util)

(deftype u64 () '(unsigned-byte 64))
(deftype u32 () '(unsigned-byte 32))
(deftype u8 () '(unsigned-byte 8))
(deftype role-code () '(unsigned-byte 6))
(deftype slot-index () '(unsigned-byte 3))
(deftype entity-id () '(unsigned-byte 32))

(defconstant +no-id+ #xFFFFFFFF)
(defconstant +u64-mask+ #xFFFFFFFFFFFFFFFF)

(defstruct (prng (:constructor %make-prng (state)))
  (state 0 :type (unsigned-byte 64)))

(defun make-prng (seed)
  (declare (type (unsigned-byte 64) seed))
  (%make-prng seed))

(declaim (inline splitmix64-next)
         (ftype (function (prng) (unsigned-byte 64)) splitmix64-next))
(defun splitmix64-next (rng)
  (declare (optimize (speed 3) (safety 1))
           (type prng rng))
  (let* ((s (logand +u64-mask+ (+ (prng-state rng) #x9E3779B97F4A7C15)))
         (z s))
    (declare (type (unsigned-byte 64) s z))
    (setf (prng-state rng) s)
    (setf z (logand +u64-mask+ (* (logxor z (ash z -30)) #xBF58476D1CE4E5B9)))
    (setf z (logand +u64-mask+ (* (logxor z (ash z -27)) #x94D049BB133111EB)))
    (logxor z (ash z -31))))

(declaim (ftype (function (prng (integer 1 #xFFFFFFFFFFFFFFFF))
                          (unsigned-byte 64))
                rng-below))
(defun rng-below (rng limit)
  "Unbiased integer in [0, limit) via rejection sampling."
  (declare (optimize (speed 3) (safety 1))
           (type prng rng)
           (type (integer 1 #xFFFFFFFFFFFFFFFF) limit))
  (let ((threshold (mod (logand +u64-mask+ (- limit)) limit)))
    (declare (type (unsigned-byte 64) threshold))
    (loop for r of-type (unsigned-byte 64) = (splitmix64-next rng)
          when (>= r threshold)
            do (return (mod r limit)))))

(defun derive-seed (root-seed domain-tag)
  "Derive independent stream seeds (init, sim, probe) with domain separation."
  (declare (type (unsigned-byte 64) root-seed domain-tag))
  (let ((tmp (make-prng (logxor root-seed domain-tag))))
    (splitmix64-next tmp)))

(defun fnv1a-64-bytes (bytes &optional (start 0) (end (length bytes)))
  "Deterministic FNV-1a-64 digest over an (unsigned-byte 8) vector."
  (declare (optimize (speed 3) (safety 1))
           (type (simple-array (unsigned-byte 8) (*)) bytes)
           (type fixnum start end))
  (let ((h #xCBF29CE484222325))
    (declare (type (unsigned-byte 64) h))
    (loop for i of-type fixnum from start below end do
      (setf h (logxor h (aref bytes i)))
      (setf h (logand +u64-mask+ (* h #x100000001B3))))
    h))
