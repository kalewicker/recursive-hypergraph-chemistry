# Behavioral novelty and retention

`classify-retention` scores one world's registered F18-style relay evidence. It compares repeatable response classes against the authored baseline roster and their expression on fresh probe seeds exactly 20 upkeep epochs after first confirmed detection. It reads existing trial CSVs.

```sh
sbcl --noinform --script scripts/f18-relay.lisp classify-retention evidence.sexp
```

## Evidence manifest

```lisp
(:schema 1 :probe-attempts 256 :terminal-epoch 30 :terminal-status :complete
 :baseline
 ((:id :author-a :assay
    (:panel "baseline.csv" :discovery-seeds (101 102) :confirmation-seeds (103 104))))
 :candidates
 ((:id :candidate-a :first-epoch 8
   :detection
   (:panel "detected.csv" :discovery-seeds (201 202) :confirmation-seeds (203 204))
   :follow-up
   (:epoch 28 :assay
    (:panel "retest.csv" :discovery-seeds (301 302) :confirmation-seeds (303 304))))))
```

Use unique keyword IDs within each roster. Panel paths are relative to the manifest. Use `:panel nil` for an unobserved panel and keep its assigned seeds. Detection and follow-up seed sets must be disjoint. Every panel shares the declared probe horizon and the response scorer's full mode, arm, and stimulus roster. Raw CSVs contain no production checkpoint clock. The manifest supplies the acquisition epoch and seed assignments, so preserve the corresponding checkpoint and probe provenance alongside it. [Panel format and class definition](relay-response.md)

Use `:evidence "detection.sexp"` in an assay to consume a panel collected together with its provenance. The collector accepts an F18 checkpoint and a comma-separated seed roster ordered by discovery block then confirmation block.

```sh
sbcl --noinform --script scripts/f18-relay.lisp collect-evidence fixture.sexp detection.sexp 105,106,107,108
```

The record carries the logical checkpoint checksum, attempt, upkeep epoch, both shell paths with generations, port assignments, and the ordered seed roster. The classifier checks the detection and follow-up clocks and compares both relay paths and port assignments when both assays use evidence records. A loss replay can also verify the opening and follow-up checkpoint checksums. Legacy CSVs continue to use manifest-supplied provenance.

## Counting classes

Detection requires a fully assayed, repeatable and nonquiescent response. An authored class with the same vector excludes novelty. If any authored panel is incomplete, novelty of an unmatched class remains unknown. The route contrast is reported separately so the endpoint can include other repeatable response classes.

A class is counted once. Its due epoch uses the earliest confirmed detection among the registered candidates with that class. Only candidates detected at that epoch can establish its retention. A successful retest reproduces the same class on every assigned intact trial and completes the full panel. A later duplicate has its own reported outcome and leaves the class's due epoch intact.

| Candidate retention outcome | Evidence |
| --- | --- |
| `:retained` | The complete retest repeats the response class. |
| `:not-reproduced` | A completed intact retest trial conflicts with the detected class. |
| `:lost` | A documented or replay-verified loss after detection and by the due epoch. A loss entry has no retest CSV. |
| `:right-censored` | The world completed before the due epoch for a confirmed class. |
| `:unknown` | Retest evidence is insufficient, including worlds that failed before follow-up. |
| `:unassessed` | Detection established no eligible class. |

The report includes the authored and candidate rosters, panel coverage, and conservative lower and upper counts over the supplied roster. An unresolved detection earlier than a confirmed class could move that class's due epoch, so the lower count excludes it. Unresolved candidates can increase the upper count, capped by the number of nonquiescent classes outside the known baseline. The point count is available when the bounds agree and the world completed. World outcomes `:failed` and `:unstarted` remain explicit.

The measure checks expression at the registered deadline and incorporates documented earlier losses. It is scoped to the registered candidates and assays. Continuous persistence between observations, dependence on an ancestral edit, and effective functional depth require separate evidence.

## Checkpoint-backed loss

A candidate with a confirmed detection can provide `:loss-checkpoint "fixture.sexp"` instead of `:loss-epoch`. Use the F18 checkpoint from the detection epoch boundary with upkeep enabled. The replay freezes the detected outer and inner shell paths, including slot generations, and checks them at completed upkeep boundaries through the due epoch or the world endpoint, whichever comes first. It records the first missing path and opening and terminal logical state checksums. The checkpoint is preserved.

Loss refers to the registered target. A replay with both shell paths still present supplies no response measurement. Use a follow-up panel to assess that response. The manifest still supplies the link between the detection CSV and its checkpoint.

In the archived F18 calibration, the required inner path `((6 3) (2 1))` first failed to resolve at upkeep epoch 4. The replay continued through epoch 20 at attempt 327,680. Two CLI runs gave identical reports and preserved the source files. This was the authored relay used for the baseline and detection, so the retained novel count was zero. [Opening probe results](relay-probe-results.md)
