(asdf:defsystem "rhg"
  :description "Recursive Hypergraph Chemistry"
  :version "0.1.0"
  :depends-on ("rhg/cli")
  :in-order-to ((test-op (test-op "rhg/tests"))))

(asdf:defsystem "rhg/core"
  :components ((:file "src/util/prng")
               (:file "src/config")
               (:file "src/snapshot")))

(asdf:defsystem "rhg/engine"
  :depends-on ("rhg/core")
  :serial t
  :components ((:file "src/store/store")
               (:file "src/work")
               (:file "src/physics/ledger")
               (:file "src/lineage")
               (:file "src/tx/tx")
               (:file "src/rule/ribbon")
               (:file "src/rule/variation")
               (:file "src/tx/containment")
               (:file "src/tx/interface")
               (:file "src/rule/execution")
               (:file "src/rule/vm")
               (:file "src/rule/catalog")
               (:file "src/physics/epochs")
               (:file "src/physics/upkeep")
               (:file "src/world")
               (:file "src/checkpoint")
               (:file "src/capture")))

(asdf:defsystem "rhg/observer"
  :depends-on ("rhg/core")
  :serial t
  :components ((:file "src/observer") (:file "src/innovation-ancestry") (:file "src/innovation")
               (:file "src/probe-response") (:file "src/behavior-retention")))

(asdf:defsystem "rhg/experiments"
  :depends-on ("rhg/engine" "rhg/observer" "sb-posix")
  :serial t
  :components ((:file "src/telemetry")
               (:file "src/innovation-replay")
               (:file "src/run-records")
               (:file "src/report")))

(asdf:defsystem "rhg/cli"
  :depends-on ("rhg/experiments")
  :components ((:file "src/cli")))

(asdf:defsystem "rhg/probes"
  :depends-on ("rhg/engine")
  :serial t
  :components ((:file "src/probes")
               (:file "src/relay-fixture")
               (:file "src/relay-structure")
               (:file "src/probe-budget")
               (:file "src/relay-native") (:file "src/relay-retention") (:file "src/flat-rule-probe")))

(asdf:defsystem "rhg/tests"
  :depends-on ("rhg/cli" "rhg/probes")
  :serial t
  :components ((:file "tests/m0") (:file "tests/m1") (:file "tests/m2") (:file "tests/upkeep")
               (:file "tests/variation") (:file "tests/decoder") (:file "tests/containment") (:file "tests/interface")
               (:file "tests/calls") (:file "tests/checkpoint") (:file "tests/observer")
               (:file "tests/report") (:file "tests/probes") (:file "tests/lineage")
               (:file "tests/innovation") (:file "tests/probe-response") (:file "tests/behavior-retention"))
  :perform (test-op (operation component)
             (declare (ignore operation component))
             (uiop:symbol-call :rhg.tests :run-tests)
             (uiop:symbol-call :rhg.tests :run-m1-tests)
             (uiop:symbol-call :rhg.tests :run-m2-tests)
             (uiop:symbol-call :rhg.tests :run-upkeep-tests)
             (uiop:symbol-call :rhg.tests :run-variation-tests)
             (uiop:symbol-call :rhg.tests :run-decoder-tests)
             (uiop:symbol-call :rhg.tests :run-containment-tests)
             (uiop:symbol-call :rhg.tests :run-interface-tests)
             (uiop:symbol-call :rhg.tests :run-call-tests)
             (uiop:symbol-call :rhg.tests :run-checkpoint-tests)
             (uiop:symbol-call :rhg.tests :run-observer-tests)
             (uiop:symbol-call :rhg.tests :run-report-tests)
             (uiop:symbol-call :rhg.tests :run-probe-tests)
             (uiop:symbol-call :rhg.tests :run-lineage-tests)
             (uiop:symbol-call :rhg.tests :run-innovation-tests)
             (uiop:symbol-call :rhg.tests :run-probe-response-tests)
             (uiop:symbol-call :rhg.tests :run-behavior-retention-tests)))
