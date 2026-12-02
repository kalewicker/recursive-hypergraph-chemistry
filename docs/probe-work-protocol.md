# M7 probe work accounting

The opt-in logical meter uses the same schema for production ticks and probe execution. It is independent of physical energy. Meter state lives outside the universe and its checkpoints.

| Work schema 1 category | Charged operation |
| --- | --- |
| Ticks and schedule | Scheduled attempts, scheduler scans and copied candidate buckets, contact-port scans, resident filters, and contact draws |
| Transactions and edits | Transaction starts with scope-path charges, dispatched edits, staged row, port, mailbox and binding writes, and the table scans for release |
| Candidates, predicates, instructions, and decode | Candidate binding checks, evaluated match predicates, VM instructions, and token lengths passed to the decoders |
| Maintenance | Epoch patch and scope scans, requests and payments, and edge, binding, and shell cleanup |
| State, checkpoint bytes, and readouts | State scans and copies during snapshotting, restoration, validation and projection, checkpoint input bytes, and probe observations |

The model charges logical operations and selected traversal lengths. Allocation, sorting comparisons, Lisp reader internals, operating system work, and report serialization are outside the tariff. Cache policy affects decode charges. The meter detects a pending charge that would exceed its allowance and signals before debit. A capped probe clone is discarded on exhaustion, including when an epoch or transaction is in progress.

For the structural panel, reserve the shared setup allowance plus every job's ceiling from at most `floor(measured production units / 4)`. The production segment counts scheduler, simulation, and maintenance work after restore. Availability excludes both spent and held reservations. Denial happens before opening the probe checkpoint. Each job has its own cap, and unused work returns to the budget after the panel. The ledger records setup and job exhaustion, charged categories, expected and emitted rows, and panel status. Previously emitted child results remain available if the partner exhausts a shared child-pair allowance.

## Fixed accounting calibration

Use the expanded F18 checkpoint from the structural relay panel. Measure two reference segments independently from that file at 262,144 and 8,388,608 production attempts. The longer fixture replay supplies an accounting reference with a known minimum tick charge. This calibration neither selects production candidates nor estimates T2 probe feasibility.

In both cases request the same seed-117 structural panel with its 16 cells at 512 attempts each. Reserve 90,000 units for shared setup, 110,000 for each of six isolated jobs, 130,000 for each of six in-situ jobs, and 150,000 for each of two independent-child pair jobs. Total reservation is 1,830,000 units. The ceilings include margin above work observed on development seed 101. Freeze both cases and the reserve before the benchmark.

Require the shorter reference to deny the whole panel and emit zero observations. Require the longer reference to fund the panel and complete all 16 observations within the fixed job caps. Reconcile each work record with its category counters and the settlement. Verify checkpoint bytes and the expected 8,192 scheduled ticks in the admitted panel.

```sh
mkdir -p runs/m7-probe-work-001
sbcl --noinform --script scripts/f18-relay.lisp prepare-controls runs/m7-probe-work-001/fixture.sexp
sbcl --noinform --script scripts/f18-relay.lisp run-work runs/m7-probe-work-001/fixture.sexp runs/m7-probe-work-001/work.csv
```
