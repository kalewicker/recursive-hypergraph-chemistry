# E02 edge response follow-up

Use all three joint-commit edge witnesses from the [cohort exposure audit](e02-cohort-exposure.md). They belong to the signature first observed at epoch 3 in seed 102, carrier `(284 1)` in patch 10. Freeze the witnesses and expected partners before running the follow-up.

| Source attempt | Anchor | Authored partner | Descendant partner | Active tokens | Follow-up attempt |
| ---: | --- | --- | --- | ---: | ---: |
| 49,180 | `(174 1)` | `(154 1)` | `(164 1)` | 21 | 376,860 |
| 78,015 | `(169 1)` | `(103 1)` | `(100 1)` | 14 | 405,695 |
| 233,518 | `(175 1)` | `(98 1)` | `(100 1)` | 6 | 561,198 |

Replay each source proposal to recover the matcher PRNG state and verify that both rules create the registered port-zero links. Repeat the pair immediately before the registered follow-up attempt, 20 upkeep epochs and the same within-epoch offset after its source. Use the same generation-qualified anchor, actor, payer and source matcher state with the later checkpoint's native ordered contacts. When needed, recycle from the payer's own spent pool to the source active balance and restore the pool after the preview. Preserve candidate loss or signature change, missing or moved anchors, unavailable authored comparators, insufficient funding and probe budget exhaustion in the assigned rows. Record signature changes at intervening upkeep boundaries and occupancy of the tested anchor port.

Score an exact repeat when both encodings commit a single edge addition linking the anchor and their respective registered partner at port zero. Record a changed pair when both commit distinct port-zero partners outside that exact pair. Equal partners indicate no contrast, and other completed responses fail to reproduce the tested edge contrast. Compare links by endpoint generation and port, independent of edge allocation slot. The fixed denominator is three follow-ups. The seed 102 cap is 347,170 comparison work units for source verification and follow-up. Production and checkpoint provenance are collected outside this meter. Run the native trajectory through the end of upkeep epoch 35. This is a development assay of three previously observed responses under a fixed input probe. It leaves spontaneous late expression, full authored-baseline novelty, and the editable/frozen comparison open.

```sh
sbcl --noinform --script scripts/e02-edge-retention.lisp
```

## Results

All three source contrasts reproduced. At follow-up, zero of three reproduced. Both encodings returned `:no-matter` at every follow-up. The payer opened with zero free matter and 33, 23, and 8 active tokens, respectively. None needed energy recycling, and all three anchors had free port zero. The carrier retained its registered signature at every sampled boundary from epoch 3 through epoch 35. Whether the edge contrast would recur at the later checkpoints with matter available remains unknown.

The six paired probes used 9,243 of 347,170 work units. A separate replay on committing clones verified all 12 branch results, both endpoint assignments for each source proposal, and the zero free matter balances at follow-up. A plain scheduler replay matched the epoch 24 and epoch 35 checksums. A repeat of the staged assay produced a byte-identical report.

Local evidence is in `runs/e02-edge-retention-001/report.sexp`, with SHA-256 `7bf5b6c996dcc774c67926bcce1170ecf36d713e4bb14d80418aa7564e1effdd`.

A later diagnostic repeated these three checkpoints after transferring one unit of matter into the payer on a private copy. [Matter diagnostic and results](e02-edge-matter.md)
