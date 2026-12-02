(defpackage #:rhg.snapshot
  (:use #:cl)
  (:export #:snapshot #:make-snapshot #:snapshot-attempt #:snapshot-fast-epoch
           #:snapshot-active-anchors #:snapshot-anchor-population #:snapshot-decoder-mode
           #:snapshot-patches #:snapshot-scopes #:snapshot-outcomes))

(in-package #:rhg.snapshot)

(defstruct (snapshot (:constructor %make-snapshot
                         (attempt fast-epoch active-anchors anchor-population decoder-mode
                          patch-data scope-data outcome-data)))
  (attempt 0 :read-only t)
  (fast-epoch 0 :read-only t)
  (active-anchors 0 :read-only t)
  (anchor-population 0 :read-only t)
  (decoder-mode :strict :read-only t)
  (patch-data nil :read-only t)
  (scope-data nil :read-only t)
  (outcome-data nil :read-only t))

(defun make-snapshot (attempt fast-epoch anchors population mode patches scopes outcomes)
  "Capture literal trees of list records and immutable atoms."
  (%make-snapshot attempt fast-epoch anchors population mode
                  (copy-tree patches) (copy-tree scopes) (copy-tree outcomes)))

(defun snapshot-patches (snapshot) (copy-tree (snapshot-patch-data snapshot)))
(defun snapshot-scopes (snapshot) (copy-tree (snapshot-scope-data snapshot)))
(defun snapshot-outcomes (snapshot) (copy-tree (snapshot-outcome-data snapshot)))
