# E02 partner preference in a later native window

Continue the same seed 102 trajectory after the verified epoch 35 checkpoint. Fix the census at native attempts 573,441 through 770,048, ending at upkeep epoch 47. Track carrier `(284 1)` and the signature with digest `10397578543440268790`, first recorded at epoch 3. Fix partner `(100 1)`, port zero, from the [previous match-support test](e02-edge-match-support.md). This window uses later scheduler proposals that were outside the previous trajectory, on the same world seed.

Record every proposal for the generation-qualified carrier. For every proposal that has the registered signature, at least one unit of free matter and at least four active tokens, enumerate every selectable match for the live descendant and its original `S2-BOND` encoding. Include the proposals where one or both rules have no match. Use the existing matcher witness procedure, the native anchor and contact order, and the unchanged resource balances. Stage the comparisons and then restore state so the native attempt runs as proposed. A hit is a single port-zero edge addition from the anchor to `(100 1)`.

For each complete comparison, compute the fraction of selectable matches that hit the target for each rule. A deterministic rejection contributes zero. Report the number of contexts where the descendant has higher, equal or lower probability, the count that repeats the earlier 8-of-8 versus 1-of-8 pattern, and the mean per-proposal probabilities across the full eligible denominator when coverage is complete. Separately report native commits and native target hits across the complete census. Preserve other signatures, resource shortfalls, incomplete, and unstarted comparisons. Verify the epoch 35 opening checksum, report signature presence at each boundary, and independently replay the epoch 47 terminal checksum. The comparison cap is 347,170 work units. This window measures recurrence on a continued trajectory using native resources. It is not an independent world-seed replication.

```sh
sbcl --noinform --script scripts/e02-edge-retention.lisp forward-window
```

## Results

The registered signature was present at all 13 boundaries and in all 5,412 target proposals. Seventeen proposals met both resource gates, and all 17 received complete comparisons. The other 5,395 proposals did not meet both gates. No proposal outside the gate committed.

| Eligible contexts | Descendant probability for `(100 1)` | Authored probability for `(100 1)` |
| ---: | ---: | ---: |
| 7 | 8/8 | 1/8 |
| 10 | 0, no match | 0, no match |

The descendant had a higher probability in seven contexts, tied in ten, and had a lower probability in zero. Across all 17 eligible proposals, the mean per-proposal probability was 7/17 (41.2%) for the descendant and 7/136 (5.1%) for `S2-BOND`. These are probabilities over each proposal's selectable matches, with each proposal weighted equally.

The native scheduler committed seven edges to `(100 1)` across the 5,412 proposals. On the actual matcher draws for those seven commits, the authored rule would have chosen a different partner six times and the same partner once. The preference recurred in proposals outside the previous window, with evidence limited to this trajectory.

The comparisons used 30,462 of 347,170 work units. Separate committing replays verified all 132 outcomes. A plain scheduler replay reconstructed all 5,412 proposals and matched the epoch 47 terminal checksum `4293960817138223096`. The new report and the earlier native and match-support reports reproduced byte for byte.

Local evidence is in `runs/e02-edge-forward-window-001/report.sexp`, with SHA-256 `84f6410b28fea2d93f41fd336d3d90583a8e9427f3c7b1ab4cc1883aaa862a91`.

The same 17 eligible contexts were used to test the two historical copy events and the role of the added binders. [Origin assay](e02-edge-origin.md)
