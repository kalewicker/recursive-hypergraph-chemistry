# Origin of the E02 edge preference

Trace seed 102 carrier `(284 1)` from initialization through the epoch 3 boundary. Verify the two endogenous `COPY-SLICE` events at attempts 483 and 45,108. Each inserted byte `2` at position 1 from carrier `(283 1)` at revision 3. Record the payer outcome, donor bytes, structural event and target bytes before and after each edit. The authored rule has one `PAT_ANY` binder. The first edit adds one state-zero, role-zero primitive binder before it. The second adds another. The guards and `OP_ADD_EDGE` operands are unchanged.

Use every jointly funded native proposal for the registered signature in the [epoch 36–47 window](e02-edge-forward-window.md). Preserve the same trajectory, the full census, all 17 eligible contexts, and the epoch 47 checksum. Enumerate every selectable match for the following encodings on the same carrier, anchor, payer, balances and ordered contacts.

| Encoding | Leading binder bytes | Purpose |
| --- | --- | --- |
| Live descendant | `2 2 3` | Native response |
| Rebuilt descendant | `2 2 3` | Sham for the temporary chain replacement |
| Immediate ancestor | `2 3` | Revert the second copy event |
| Original `S2-BOND` | `3` | Revert both copy events |
| Equal-length unrestricted binders | `3 3 3` | Keep three binders and remove both state and role restrictions |

Score the probability of adding the registered port-zero edge to `(100 1)` over selectable matches in each context. Record match registers as well as outcomes so unused binder assignments can be distinguished from changes to the endpoint register. Compare the immediate ancestor with the sham to test whether the second copy was needed for the preference. Compare the equal-length control with the sham to test whether retaining the extra binders without their restrictions is sufficient. Keep unavailable, exhausted and unstarted results. The comparison cap is 347,170 work units. Trace replay, native census and checkpoint provenance are outside that cap. This is an intervention on a single trajectory using the previously measured forward contexts.

```sh
sbcl --noinform --script scripts/e02-edge-retention.lisp edge-origin
```

## Results

Both copy events committed and consumed two free matter units each. The first produced the one-copy ancestor, and the second produced the signature observed at epoch 3. The installed donor supplied the same byte in both events.

| Encoding | Partner choices in each of the seven matching contexts | Probability of `(100 1)` |
| --- | --- | ---: |
| Live descendant | All eight select `(100 1)` | 8/8 |
| Rebuilt descendant | All eight select `(100 1)` | 8/8 |
| Immediate ancestor | All eight select `(100 1)` | 8/8 |
| Original `S2-BOND` | Eight distinct partners, including `(100 1)` | 1/8 |
| Equal-length unrestricted binders | All eight select `(96 1)` | 0/8 |

All five encodings returned `:no-match` in the other ten eligible contexts. The first copy alone was sufficient to recover the descendant's preference on the seven matching late inputs. The rebuilt sham reproduced every live register assignment and outcome.

The bond action reads the partner from register `V2`. In the ancestor, descendant and unrestricted control, the depth-first search filled its eight-match limit by varying the last, unused binder while `V2` stayed fixed. Changing both restrictive binders to `PAT_ANY` left that concentration intact and moved the chosen partner from `(100 1)` to `(96 1)`. The extra bindings allow several matches to share a partner, and the binder restrictions affect which partner fills the list in these contexts.

All 85 input-by-encoding comparisons completed, using 111,910 of 347,170 work units. Separate committing replays confirmed all 330 outcomes and both paid copy events. The forward census and epoch 47 checksum matched the earlier run, and the origin report reproduced byte for byte.

Local evidence is in `runs/e02-edge-origin-001/report.sexp`, with SHA-256 `9248abc3132a2b087aaed5415dbe57910ec3ccb81217af46ce46aadaeaa34859`.

The complete match counts distinguish the effect of binder restrictions from the concentration caused by the search budget. [Match counts by partner](e02-edge-match-projection.md)

A four-seed follow-up tracked recurrence of the original binder insertion on the authored `S2-BOND` carriers. [Fresh-seed recurrence](e02-binder-recurrence.md)
