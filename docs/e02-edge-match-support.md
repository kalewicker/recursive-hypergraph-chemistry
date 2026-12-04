# E02 edge choices across matcher draws

Use the five fixed checkpoint inputs and nine installed encodings from the [authored repertoire comparison](e02-edge-authored-baseline.md), plus the live descendant. Keep each checkpoint's actor, anchor, payer, balances and ordered contacts. This diagnostic varies only which collected match the rule executes.

E02 collects up to eight matches in native contact order under its normal search budget. Calls are disabled and the rule's actions use no further random draws. For each input and encoding, recover the exact list of matches available immediately after the attempt fee. Execute each selectable match once through the ordinary staged rule path. Find a witness PRNG state for each match index by scanning states 0 through 255 in ascending order and taking the first state that draws that index. Exclude the checkpoint's native matcher state. Preserve any index with no witness as untested. Run one representative trial for an inert encoding or a rule with no matches, since the matcher has no random choice in either case.

Record the ordered register assignments, native match index, witness states, outcomes and generation-qualified partners for every input and encoding. Check the native descendant choice and the original `S2-BOND` choice against the observations already recorded. Use the same single port-zero edge readout. Report whether the native endpoint is reachable by any authored encoding, and how many selectable matches in each rule lead to that endpoint. These fractions are conditional on the fixed input and the matcher’s uniform draw over collected matches. The assay does not vary contacts, resources, or the scheduler. Keep all 50 assigned input-by-rule comparisons and preserve unsupported or unfinished cells. Cap the match collection, reconstruction and staged executions at 347,170 work units. Verify the unchanged native trajectory through epoch 35.

```sh
sbcl --noinform --script scripts/e02-edge-retention.lisp match-support
```

## Results

`S2-BOND` could make the descendant's edge at all five checkpoints. At each checkpoint it chose partner `(100 1)` on one of eight matches. The descendant chose `(100 1)` on all eight matches. Thus the endpoint was already reachable by an authored rule, and the descendant made that choice more consistently on these fixed inputs.

| Rule | Selectable matches at each input | Matches that link to `(100 1)` | Conditional probability |
| --- | ---: | ---: | ---: |
| Live descendant | 8 | 8 | 100% |
| `S2-BOND` | 8 | 1 | 12.5% |

`S2-BOND` reached the same eight distinct partners at every checkpoint, namely slots 96, 97, 98, 100, 101, 104, 105 and 106, all generation 1. The other eight authored encodings produced no matching port-zero link under any selectable match. The original scheduler draws selected other partners for `S2-BOND`, consistent with the [single-draw comparison](e02-edge-authored-baseline.md). The support check resolves endpoint reachability for these five inputs. It leaves the frequency of this partner preference in new contexts or independent runs unmeasured.

All 50 input-by-rule cells completed. The assay verified 160 selectable matches and 30 deterministic outcomes using 89,540 of 347,170 work units. Separate committing replays verified all 190 outcomes, and a plain scheduler replay reproduced the epoch 35 terminal checksum. Both the support report and the earlier single-draw report reproduced byte for byte.

Local evidence is in `runs/e02-edge-match-support-001/report.sexp`, with SHA-256 `41d02705511eff70d4d2c63ef0062ea8609dc8d69ab5345ebdc3e6ecf09d61af`.

A later census enumerated all selectable matches on every jointly funded proposal from epochs 36 through 47. [Forward-window results](e02-edge-forward-window.md)
