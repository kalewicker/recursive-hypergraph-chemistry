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

This evaluator reports immediate attribution and scoped ribbon reads. Mixed ancestry across generations, repeatable behavioral classes, and verified innovation chains require additional evidence. Every signature's probe status is `:unprobed`. A full census after each committed attempt makes this command suitable for bounded diagnostic replays.

## Verification

The authored generator first produces a second copy of the seed signature, then a distinct downstream rule that executes successfully. The fixture covers rollback, version-specific attribution, and canonical deduplication. The composition fixture recovers committed call and splice reuse. The retention fixture crosses all three horizons and includes a loss at the 20-epoch boundary, reappearance, and right censoring. In the scheduled E03 regression, the report's frame and call counts agree with engine totals and its work count and terminal state match an unobserved replay.

All six E00–E05 profiles also matched their archived terminal checkpoints byte for byte at seed 101 after 106,496 attempts each. Metered simulation work and root-frame commit counts agreed with unobserved execution. Two CLI runs from the same E03 checkpoint produced byte-identical reports and preserved the checkpoint. [Archived replay baselines](telemetry-regression.md)
