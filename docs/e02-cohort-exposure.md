# E02 cohort exposure

Use all six generation-qualified nominations from the earlier E02 feasibility run. The fixed roster is seed 101 at epoch 1 with slots 265, 266, 272, and 274, and seed 102 with slot 284 at epochs 1 and 3. All six have generation 1. Verify each signature digest at detection. Follow the original editable trajectories through epoch 24. A candidate's observation window closes at its first sampled absence or after 20 upkeep epochs.

Count every proposal for the nominated slot during its observation window. Classify proposals for another signature, proposals without the attempt fee, and fee-funded proposals for the registered signature. The fee-funded group includes attempts that might run out of energy during their actions. Sample ranks 1, 9, 17, and so on separately for each nomination, before observing the outcome.

Preview the live encoding and the same carrier's initialization encoding on the actual anchor, payer, contact list, and matcher seed. Restore the world before running its original proposal. Compare outcomes and committed root vertex, edge, and pool effects. Count syntax operations separately. A match or commit difference does not by itself establish behavioral novelty against the entire authored repertoire.

Each seed uses its prior paired cap of 348,653 or 347,170 work units for the shared comparison meter. Meter carrier reconstruction and both previews. Count the production trajectory and proposal census outside the probe meter. Preserve unsupported authored replacements, exhausted work, and unstarted comparisons. Access to the authored comparator requires an intact chain of sufficient material and the original ribbon binding layout. The experiment uses two development trajectories.

```sh
sbcl --noinform --script scripts/e02-cohort-exposure.lisp
```

## Results

All 127 scheduled comparisons completed. The seed 101 comparisons spent 155,657 of 348,653 work units. The seed 102 comparisons spent 51,100 of 347,170 work units. Both trajectories completed epoch 24 with zero disagreements between the previewed and observed native outcomes.

| Seed | Slot | Detection epoch | First sampled absence | Fee-funded proposals | Compared | Outcome differed | Root or pool effects differed |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 101 | 265 | 1 | — | 197 | 25 | 0 | 0 |
| 101 | 266 | 1 | — | 181 | 23 | 0 | 0 |
| 101 | 272 | 1 | — | 174 | 22 | 18 | 13 |
| 101 | 274 | 1 | — | 177 | 23 | 21 | 16 |
| 102 | 284 | 1 | 3 | 2 | 1 | 0 | 0 |
| 102 | 284 | 3 | — | 257 | 33 | 0 | 3 |

The later slot-284 nomination produced different root edge effects on three sampled proposals where both encodings committed. The slot-272 and slot-274 nominations differed in proposal outcomes. These comparisons establish local response differences against each carrier's initialization encoding on the sampled development trajectories. Behavior against the full authored repertoire and retention of the measured responses remain open.

An independent pass replayed the 127 pairs with committing attempts on cloned worlds and reproduced both terminal checksums with an uninstrumented scheduler. The report reproduced byte for byte. The previous single-nomination census also reproduced byte for byte after the shared preview change.

Local evidence is in `runs/e02-cohort-exposure-001/report.sexp`, with SHA-256 `75d022847251ba08237ab6daa1035b906cb5ebb432fdaa1817b5ba24a82b1c2f`.

All three joint-commit edge contrasts were replayed 20 upkeep epochs after their original proposals. [Edge response follow-up](e02-edge-retention.md)
