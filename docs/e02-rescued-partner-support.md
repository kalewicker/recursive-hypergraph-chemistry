# Partner choices of rescued E02 rules

Replay the three rescued branches from the [retention run](e02-rescued-rule-retention.md). Use all 40 proposals in which a one-copy or two-copy recipient opened with at least one free matter unit and four active tokens. The fixed allocations are 9 for seed 103, 6 for seed 104, and 25 for seed 106. Include every eligible proposal, including rejected attempts. Reproduce the original branch openings, trajectories, shams, and deadlines.

At each eligible proposal, use the same actor, anchor, payer, balances, and ordered contacts to compare the live rule and the original `S2-BOND` encoding on that carrier. Enumerate all selectable assignments under the native eight-match and 256-check limits with the existing [matcher witness method](e02-edge-match-support.md). Restore the native matcher state before letting the native proposal run. A successful outcome requires a single port-zero edge from the anchor. Verify the live prediction under the native draw against the actual outcome and partner.

For each rule and context, report the probability of forming an edge, the number of distinct partners, and the share of all selectable assignments giving its most frequent partner. Each rejection contributes zero edge probability. Report concentration differences across the full denominator and separately where both encodings can form an edge. This compares concentration without fixing a seed-specific partner identity. Keep unavailable or unstarted comparisons in the assigned roster. Cap the paired probes at 347,170 work units, in addition to the original branch setup cap and fixed production horizons. The assisted branches provide a test of matcher behavior on fresh inputs. They do not measure spontaneous recurrence or late behavior without native resources.

```sh
sbcl --noinform --script scripts/e02-selector-edge-removal.lisp partner-support recurrence.sexp selector-removal.sexp retention.sexp
```

## Results

All 40 comparisons completed in 68,114 of 347,170 work units. Both rules formed an edge in seven contexts and neither matched in the other 33. In every committing context the rescued rule chose one partner on all eight selectable assignments. `S2-BOND` chose eight distinct partners, including the rescued partner, so its share for that partner was 1/8.

| Seed | Funded proposals | Both rules could form an edge | Rescued rule concentrated all eight choices on one partner | Neither rule matched |
| ---: | ---: | ---: | ---: | ---: |
| 103 | 9 | 1 | 1 | 8 |
| 104 | 6 | 0 | 0 | 6 |
| 106 | 25 | 6 | 6 | 19 |

Across all 40 proposals, the rescued rule had a higher modal partner share in seven contexts, tied in 33, and had a lower share in zero. The chosen partner varied across inputs. The effect therefore recurred on two assisted trajectories under native matcher limits. It remained a change in how the matcher weighted partners already available to `S2-BOND` on these inputs.

Independent committing replays verified all 178 outcomes and the three rescued branch checksums. The six-branch retention record, the earlier origin and match-projection reports, and the new support report reproduced byte for byte.

Local evidence is in `runs/e02-rescued-partner-support-001/report.sexp`, with SHA-256 `a013bd6c22ad7b7f4866823c7dd01e6259ff0635d78582cac9dd9856a72ef419`.

Each of the seven edge responses was followed at the same anchor 20 upkeep epochs later. [Response follow-up](e02-rescued-response-followup.md)
