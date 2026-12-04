# E02 edge response with matter available

Use all three late checkpoints from the [original edge follow-up](e02-edge-retention.md). Both encodings stopped at `:no-matter` at these checkpoints. This diagnostic changes the resource balance on private copies to test whether the original edge choices are still reproducible.

| Follow-up attempt | Opening checksum | Source matcher state |
| ---: | ---: | ---: |
| 376,860 | `12080996779020384997` | `18060865320797960025` |
| 405,695 | `1338595275470681841` | `11628869588517703926` |
| 561,198 | `4068737514704111905` | `17533513374244823207` |

Replay the seed 102 trajectory and verify each opening checksum and source matcher state. At each opening, restore one private world and stage the authored and descendant encodings first at the original zero matter balance. Then move exactly one free matter unit from the lowest-indexed patch outside the payer's contact neighborhood with a positive balance, and stage the same encodings again. Validate conservation after the transfer. Both conditions use the original anchor, actor, active energy, ordered contacts and source matcher state. Confirm both control outcomes are `:no-matter`. If no donor is available, preserve the control result and mark the treatment unavailable.

Use the original edge scoring. Report all three treated checkpoint outcomes, including exact repeats, changed partners, equal partners, other responses, and incomplete trials. Freeze the roster and keep the original 35-epoch trajectory and terminal checksum. The diagnostic cap is 1,200,000 work units, allowing for three checkpoint restores that were outside the original staged assay. Meter source comparisons, checkpoint cloning, conservation checks and paired previews. No further allocation is available after exhaustion. This tests expression with matter supplied at three saved contexts on one development trajectory. The original zero-of-three result under native resources stands.

```sh
sbcl --noinform --script scripts/e02-edge-retention.lisp matter
```

## Results

Both encodings formed a single port-zero edge at all three checkpoints once matter was available. The two encodings chose different partners in all three treated trials. Zero trials reproduced both original partners. Both encodings returned `:no-matter` in all three untreated controls. Patch 0 supplied the unit at each checkpoint and went from 30 to 29 free matter units on the copy. Opening active energy was 33, 23, and 8 tokens, respectively, in both conditions.

| Follow-up attempt | Authored partner with matter | Descendant partner with matter | Result |
| ---: | --- | --- | --- |
| 376,860 | `(98 1)` | `(108 1)` | Changed partners |
| 405,695 | `(106 1)` | `(108 1)` | Changed partners |
| 561,198 | `(98 1)` | `(108 1)` | Changed partners |

In these late contexts, one unit of matter enabled the rules to express different edge choices. The original endpoint pairs did not recur. The resource intervention leaves the frequency of spontaneous expression and the range of conditions that preserve the response unmeasured.

All three treated and untreated pairs completed using 748,749 of 1,200,000 work units. Separate committing runs confirmed all 12 outcomes, the six added edges, and consumption of one matter unit in each successful branch. An uninstrumented replay matched the original trajectory checksum through epoch 35. Both the original and the new reports reproduced byte for byte.

Local evidence is in `runs/e02-edge-matter-001/report.sexp`, with SHA-256 `50d78d53b5c156a543149d94c067174fc9ebfcb0b21ac68051a7be982405f8fc`.

A subsequent census tracked edge choices after the retention deadline using the native resource balances and matcher draws. [Late native census](e02-edge-native.md)
