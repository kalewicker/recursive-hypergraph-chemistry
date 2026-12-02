# Retained rule novelty

`innovation` replays a checkpoint to an absolute attempt limit and writes one schema-1 S-expression. It measures executable rule signatures within that replay interval. The checkpoint is read-only.

```sh
sbcl --noinform --script scripts/rhg.lisp innovation --checkpoint e01.sexp --until 32768 > innovation.sexp
```

## Appearance and use

The census runs at the starting checkpoint, after each committed attempt and completed upkeep epoch, and at the endpoint. A commit and an upkeep epoch on the same attempt share a census, so their individual effects inside that step remain unresolved. The census walks live carrier scopes and uses the active decoder and the observer's canonical representation. It compares the full representation, including the canonical bytes. Copies with the same signature count as one rule.

- **Baseline** signatures are already present when capture starts. Their earlier history is outside the replay interval.
- **New** signatures first enter the executable population during the interval. Each birth records its attempt, upkeep epoch, and a representative scoped carrier version. A transaction birth includes the lineage event ID, actor revision, observed ribbon dependencies, and a matching edit or splice when available. Upkeep-only births are exogenous. Births coincident with both a commit and upkeep have unresolved origin.
- **Use-only** signatures appear in committed execution or splice records without appearing in a census. A transaction can execute a staged version and replace it before committing, for example.

Each record contains the first successful frame's lineage ID and location, root-frame and nested-call counts, and executable splice-donor counts. Multiple uses in one transaction are counted individually. Failed transactions contribute no committed uses. The report includes the number of new signatures per logical simulation work unit. Census and attribution overhead are excluded from that denominator.

## Ancestry lookback

Each transaction birth reports its immediate origin and a separate `:observed-ancestry` summary. The observer walks captured vertex and ribbon read dependencies back from the birth event through an inclusive attempt window. The default is 81,920 attempts, equivalent to five regular upkeep intervals. Use `--ancestry-attempts N` to declare another window. A zero lookback includes earlier event IDs on the same attempt.

The summary counts each reachable prior event once and reports its origin, the latest observed perturbation, and the longest observed dependency path in edges. An endogenous birth with a reachable fixture or perturbation has a `:mixed` observed origin mix. Its immediate origin remains endogenous. A birth after the same ancestor ages out reflects the new window. The original birth report retains its historical attribution.

`:capture-start-limited`, `:expired-parent-count`, and `:truncated-event-count` report where observation coverage limits the result. Known parents older than the lookback are expired. Baseline versions and untracked read types have no parent IDs. Observed depth is a lower bound on the captured dependency graph. The report leaves ancestry empty for baseline, upkeep-only, and unresolved simultaneous commit and upkeep births. The observer consumes consecutive commit IDs, beginning at 1. [Transaction lineage and perturbation labels](lineage.md)

## Retention

Retention follows a signature across all carriers. The first spell continues while at least one executable copy is present at each census. The horizons are 5, 20, and 100 completed upkeep epochs after first appearance.

| Status | Meaning |
| --- | --- |
| `:retained` | The first spell reached the horizon. |
| `:lost` | The first spell ended before reaching the horizon. |
| `:right-censored` | Capture ended while the first spell was still present and the horizon was unreached. |
| `:baseline` | The signature was present at capture start and is outside the new-signature retention cohort. |
| `:unobserved` | The signature was seen only in committed uses. |

First loss and last confirmed presence are reported as census clocks. Later sightings increment reappearances. They leave the first spell's result intact. With upkeep disabled, no upkeep horizons elapse.

Observed dependency paths include candidate reads. Establishing which reads were necessary, whether behavior was repeatable, and whether an innovation chain was functional requires intervention evidence. Every signature's probe status is `:unprobed`. A full census after each committed attempt makes this command suitable for bounded diagnostic replays.

## Verification

The authored generator first produces a second copy of the seed signature, then a distinct downstream rule that executes successfully. The fixture covers rollback, version-specific attribution, and canonical deduplication. The composition fixture recovers committed call and splice reuse. The retention fixture crosses all three horizons and includes a loss at the 20-epoch boundary, reappearance, and right censoring. In the scheduled E03 regression, the report's frame and call counts agree with engine totals and its work count and terminal state match an unobserved replay.

All six E00–E05 profiles also matched their archived terminal checkpoints byte for byte at seed 101 after 106,496 attempts each. Metered simulation work and root-frame commit counts agreed with unobserved execution. Two CLI runs from the same E03 checkpoint produced byte-identical reports and preserved the checkpoint. [Archived replay baselines](telemetry-regression.md)

The perturbation fixture traces a host edit through a subsequent ribbon-driven birth and checks that a failed intervention produces no event. The ancestry-window fixture checks a shared ancestor across two branches, exclusion of an unrelated event, a truncated read set, and expiration just beyond the inclusive boundary.

The same E00–E05 replay regression passed with ancestry enabled. In the E02 CLI replay at seed 101, the default window found observed birth depths up to 31 edges. A zero-attempt window gave depth zero for every scheduled birth. Both windows reported the same number of new signatures and the same simulation work, and repeated default-window runs produced identical reports.
