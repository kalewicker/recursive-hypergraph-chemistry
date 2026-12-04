# E02 edge choices counted by partner

The [direct matcher enumeration](e02-edge-match-cap.md) exhausted its fixed work cap. Keep that run's outcomes and use a separate exact counting method on the same 17 funded contexts and the same three encodings. Compare both native matcher prefixes with the complete set of assignments. Fix the cap at 347,170 work units for this counting diagnostic. Verify the native trajectory through epoch 47.

Verify that all three encodings have only two port-zero vacancy guards, on `V1` and `V2`, and the same binary edge-add action. A free anchor port is required. Count the distinct local primitive contacts other than the actor and anchor. Let `m` be their count and `r` the count with state and role both zero. Each possible `V2` must have a free port zero. For the authored rule it has one assignment. For the unrestricted three-binder control it has `(m - 1)(m - 2)` assignments. For the descendant it must also satisfy the state and role restriction and has `(r - 1)(m - 2)` assignments. The other registers only require distinct primitive values from their respective binder sets. Record zero assignments when the necessary candidates are absent.

Stage the edge action once for each distinct partner and preserve any branch that fails to add the edge. Compare the grouping with the completed direct profiles and check that both native prefixes fit within the calculated counts by partner. Report, for each rule and input, the share of all assignments that add the edge to `(100 1)` and the share among distinct legal partners. Keep all 51 assigned input-by-encoding comparisons and preserve incomplete outcomes. This tests a hypothetical selection policy on fixed contexts.

```sh
sbcl --noinform --script scripts/e02-edge-retention.lisp match-projection
```

## Results

All 51 profiles completed in 92,598 of 347,170 work units. The seven contexts that matched gave the same results in each policy. The other ten gave no matches in any policy.

| Encoding | Target share, native limits | Target share, 256 checks only | Legal partners, complete search | Target share, complete search |
| --- | ---: | ---: | ---: | ---: |
| Original `S2-BOND` | 1/8 | 1/66 | 66 | 1/66 |
| Live descendant | 8/8 | 216/216 | 28 | 1/28 |
| Equal-length unrestricted | 0/8 | 0/224 | 66 | 1/66 |

Within each rule, all legal partners had equal numbers of assignments in the complete search. Sampling complete assignments and sampling distinct legal partners therefore give the same target share here. The restriction narrowed the partner set from 66 to 28. Under the 256-check budget, the descendant's early matches all used `(100 1)` even when the eight-match limit was removed. Completing the search exposed 27 other partners. The native preference combines a genuine restriction on legal partners with a much stronger concentration from bounded search on these inputs.

Independent enumeration of the unused binder combinations verified all 51 counts. Committing checks confirmed all 1,120 distinct edge outcomes across the contexts and encodings. All 27 profiles from the direct run agreed with the counting diagnostic, apart from the complete search's check count, which the counting method does not measure. The report reproduced byte for byte and preserved the epoch 47 native checksum.

Local evidence is in `runs/e02-edge-match-projection-001/report.sexp`, with SHA-256 `f490241fecb1e2c9bc66834b41046fa5d89e7c88b8e4170bd3e152bb11a36331`.
