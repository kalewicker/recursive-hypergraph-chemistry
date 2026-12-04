# E02 edge choices against the authored repertoire

Use the nine distinct ribbon encodings installed by the seed 102 E02 initializer. Verify the physical roster before advancing the world. Each of `S1-FLIP` through `S9-RETAG` has four identical encodings in the opening world, for 36 carrier instances. Compare each encoding once per input on the same target carrier `(284 1)`. This holds the reaction site fixed across rules.

Use all five native edge contrasts from the [late census](e02-edge-native.md). Replay the original trajectory, verify the following proposals, and use their native anchors, payer 10, resource balances, ordered contacts, and matcher states. The native descendant links its anchor to port zero on `(100 1)` at every registered proposal.

| Native attempt | Anchor | Expected `S2-BOND` partner |
| ---: | --- | --- |
| 438,327 | `(162 1)` | `(97 1)` |
| 450,596 | `(175 1)` | `(105 1)` |
| 458,820 | `(171 1)` | `(105 1)` |
| 475,137 | `(170 1)` | `(106 1)` |
| 557,220 | `(174 1)` | `(101 1)` |

Rebuild each authored chain in the carrier with the existing matter-conserving comparison helper, preserving its boundary and returning any spare chain matter to its own internal pool. Stage the rule once, restore the matcher and carrier, and let the original proposal commit. An authored hit requires a commit with the same single port-zero link as the native descendant. Record all 45 assigned cells, their outcomes and partners, and any unavailable, exhausted, or unstarted comparisons. The comparison cap is 347,170 work units for reconstruction and staged execution. Native trajectory replay and checkpoint provenance are outside the cap. Verify that the epoch 35 terminal checksum matches the late census.

Report matches per input and across the whole five-input panel. An input with no hit and incomplete coverage is unresolved. A fully covered input with no hit establishes absence for that input under the fixed matcher state and readout. The assay does not cover alternate matcher draws, collective interactions among authored rules, or an independent editable/frozen comparison.

```sh
sbcl --noinform --script scripts/e02-edge-retention.lisp authored-baseline
```

## Results

All 45 assigned cells completed within 68,820 of 347,170 work units. None of the nine installed encodings reproduced the descendant's edge on any of the five registered proposals. `S2-BOND` was the only authored rule to add a port-zero edge, and it chose the different partner listed above on every input.

| Authored encoding | Outcome on the five inputs |
| --- | --- |
| `S1-FLIP`, `S3-BREAK`, `S9-RETAG` | `:no-match` |
| `S2-BOND` | Committed a port-zero edge to a different partner |
| `S4-XFER`, `S5-ENCAP`, `S6-RELEASE` | `:invalid-carrier` under E02's disabled interface and hierarchy opcodes |
| `S7-MUTATE` | Committed with no new port-zero link |
| `S8-SPLICE` | `:no-matter` |

The opening world held 36 authored carriers, of which 24 were executable under E02. The panel had 30 trials of the six executable encodings and 15 decoder rejections for the three inert encodings. The absence result applies to the five generation-qualified endpoint choices under their actual matcher draws. The same authored rule may choose another partner on a different draw.

Independent committing replays confirmed all 45 authored outcomes, the five native links, and the opening carrier census. A plain scheduler replay reproduced the terminal checksum. A rerun reproduced the report byte for byte, and the three earlier edge reports remained byte-identical.

Local evidence is in `runs/e02-edge-authored-baseline-001/report.sexp`, with SHA-256 `d0c9c002acbbbcda9119febe347fde2a0e8aaea901b3ff61378d23f229396d35`.

A subsequent test covered every selectable match at the same checkpoints. `S2-BOND` could reach the descendant's partner on one of eight matches per input. [Match support results](e02-edge-match-support.md)
