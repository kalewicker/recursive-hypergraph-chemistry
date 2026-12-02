# Transaction lineage

`trace --checkpoint FILE --until ATTEMPTS` replays a saved world to an absolute attempt limit and streams one Lisp property list per committed transaction. The last line is a schema-1 `:lineage-summary` with the start attempt, terminal attempt, and total events. The replay leaves the input checkpoint intact. Check the exit status and summary before treating the stream as complete.

```sh
sbcl --noinform --script scripts/rhg.lisp trace --checkpoint e01.sexp --until 32768 > lineage.sexp
```

## Reading an event

| Field | Meaning |
| --- | --- |
| `:id` | Commit sequence starting at 1 for this capture. Dependencies point to smaller IDs in the same capture. |
| `:attempt`, `:fast-epoch`, `:upkeep-epoch` | Clocks at commit. An epoch boundary scheduled on that attempt is processed afterward. |
| `:scope-path`, `:payer`, `:actor`, `:anchor`, `:origin` | Scope path from the root, paying patch in that scope, actor with ribbon version, anchor, and origin. An origin is `:endogenous` for a ribbon-driven transaction, `:fixture` for a direct host transaction, or `:perturbation` for an explicitly labeled host intervention. Direct transactions may share an attempt clock. |
| `:dependencies` | Earlier captured writers of vertex rows read through the transaction overlay and of exact ribbon versions read for execution, editing, or splice. Each entry has the writer event ID, kind, scoped record identity, and scope path at the read. Identities include slot and generation. Ribbon identities also include version. |
| `:dependencies-truncated` | The transaction observed more than 128 distinct dependencies on captured writes. The list retains the first 128 in observation order. |
| `:vertex-effects`, `:edge-effects` | Before and after values of written rows in the transaction scope, ordered by slot. A missing row is `nil`. |
| `:staged-pool-delta` | Net matter, active energy, and spent energy change across staged pool writes, including the successful attempt's base fee. Coarse accounting across touched pools. |
| `:structural-ancestry` | Committed ribbon edit and splice records in operation order, with target versions and donor identities where applicable. |

The dependency graph records reads encountered during a successful transaction, including candidate checks. It is evidence of observed data flow. Establishing that a particular read was necessary requires an intervention. Baseline rows and versions from the checkpoint have no writer IDs. Aborts pay their normal attempt fee but contribute no events or writers. The capture covers the engine's transaction overlay, with gaps for scheduler reads, edge and mailbox reads, maintenance, source and recycling events, and changes inside newly materialized scopes. Pool deltas do not identify the history of individual resource units. Retained novelty and innovation attribution require separate measurements.

## Keeping a bounded window

The Lisp API `rhg.engine:call-with-lineage` runs a zero-argument function and returns a recorder with a default window of 256 committed events. `rhg.engine:lineage-count` gives the total and `rhg.engine:lineage-events` gives detached retained events in ascending order. A retained event may reference a writer older than the window if its row or ribbon version was still live. Weak writer keys allow obsolete records to be collected. Each capture starts with fresh IDs and writer indexes.

Supply `:emit` to receive a detached event as each transaction or simulation step completes. The CLI uses `:window 0` and a sink to save the full stream without holding a ring. A sink error stops the replay with the current step's outcome and epoch updates already applied. Keep the sink read-only with respect to simulation state.

Supply `:rule-uses t` to include `:rule-uses` in each event. It records the canonical signatures and versioned locations of the root frame, nested calls, and executable splice donors encountered in that successful transaction. [Retained rule novelty](innovation.md)

For an authored intervention during capture, pass `:lineage-origin :perturbation` to `rhg.engine:transact`. The label applies to the committed trace event. Existing physical ribbon-event records still store their ordinary origin and remain part of the checkpoint format.

## Verification

The authored generator fixture exercises an edit to a latent rule, the resulting rule's edit to a downstream rule, and execution of that downstream version after an aborted splice. Tests also cover slot reuse, pool and edge effects, the window boundary, and sink failure. The scheduled E03 replay compares canonical world state with tracing enabled and disabled and checks that repeated captures retain the same events.

In the checkpoint regression, all six E00–E05 profiles ran with tracing enabled through 106,496 attempts at seed 101. Each captured event count equaled the commit count, and each terminal checkpoint matched the corresponding archived Stage 1 checkpoint byte for byte. Two CLI traces of E03 from attempt 4,096 to 16,384 produced identical streams with 110 events each and preserved the input checkpoint. [Archived Stage 1 results](telemetry-regression.md)
