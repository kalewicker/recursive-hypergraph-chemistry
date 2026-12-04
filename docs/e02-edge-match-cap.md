# E02 edge choices beyond the eight-match cap

Use the 17 funded proposals from the seed 102 [forward window](e02-edge-forward-window.md). Compare the original `S2-BOND`, the live descendant, and the same-length unrestricted control from the [origin assay](e02-edge-origin.md). Keep the native actor, anchor, payer, resources and ordered contacts. All three encodings must decode to the same single action, `OP_ADD_EDGE V1:0 V2:0`.

For each encoding, measure three assignment lists. The first uses the native limits of eight matches and 256 candidate checks. The second permits any number of matches within the same 256 checks. The third runs to completion. With `n` contacts and `b` binders, use `1 + n + n² + … + nᵇ` as the bound for both checks and returned matches. Group assignments by `V2`. Stage the shared edge action once per distinct partner to verify whether it would commit. This is sufficient because no other register affects the action. Keep assignments that fail to add the edge in the denominator for uniform assignment sampling.

Report the registered partner `(100 1)` under uniform sampling of each assignment list. Also report its probability when sampling uniformly among distinct legal partners in the complete list. These are hypothetical choices at fixed checkpoints. The native scheduler still uses its historical limits and draws. Keep all 51 assigned input-by-encoding comparisons and preserve incomplete and unstarted cases. The cap is 2,500,000 work units for reconstruction, matching, grouping and staging. Verify the native trajectory through epoch 47.

```sh
sbcl --noinform --script scripts/e02-edge-retention.lisp match-cap
```

## Results

The direct run completed nine of 17 contexts and 27 of 51 input-by-encoding profiles. It exhausted its 2,500,000 work units in the tenth context at attempt 651,325. Seven subsequent contexts were unstarted. All rows through epoch 47 were preserved and the native checksum matched.

In both completed contexts with a match, the descendant had eight assignments for `(100 1)` at the native limit, 216 assignments for that partner when only the 256-check limit was kept, and 77,616 assignments over 28 legal partners in the complete enumeration. Its share for `(100 1)` in the complete list was 1/28. The authored rule reached 66 partners in 89 checks, with equal assignment counts. Seven completed contexts returned no matches in every condition.

The first execution was interrupted before any report after the uncapped query exposed repeated list-length scans in the matcher. The matcher now keeps a running match count. The original forward and origin reports reproduced byte for byte after this change. The registered direct pass used the original cap and reproduced its partial report byte for byte. [Complete counts from the separate counting diagnostic](e02-edge-match-projection.md)

Local evidence is in `runs/e02-edge-match-cap-002/report.sexp`, with SHA-256 `6d75356288e2084028a95a492c2cd9f80520da19559b6c57f9f39c4acbc5b120`.
