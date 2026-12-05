# E03 calls and literal expansion on matched proposals

Use the four call-enabled E03 engineering seeds 101–104 and the same 65,536-attempt horizon. Each world opens with four authored callers and two callable helpers per caller. Observe every root proposal for an opening caller. Count proposals for a missing or changed encoding and proposals with no active tokens separately. Among the remaining fee-funded proposals, compare ranks 1, 9, 17 and so on per seed, before observing the outcome. Keep low-energy proposals in the comparison.

For each sampled proposal, stage the live caller and the existing same-length literal expansion on the same carrier, anchor, payer, balances, ordered contacts and opening matcher state. Leave both helpers in place. Read committed root vertex and edge effects separately from pool deltas. Record terminal statuses, the matcher state following each preview, and the native progression. Restore state before the actual call-enabled attempt. Verify the predicted live outcome and compare the terminal checksum with a plain scheduler replay. The original [E03 engineering panel](call-viability.md) compared separate trajectories. This check pairs the reaction inputs.

For joint commits, report whether the root effects agree and whether the call sequence pays exactly two more active tokens. Report status-only contrasts and separate the active-energy bands 1–3, 4–5, and 6 or more. Preserve unsupported replacements, exhausted work, and unstarted comparisons. Cap carrier replacement and paired previews at 347,170 work units per seed. The native trajectory and census are outside that cap.

The literal expansion is the registered comparator for this authored caller and helper pair. This assay does not establish general expansion equivalence, behavioral retention, or a reuse advantage under a growing instruction repertoire.

```sh
sbcl --noinform --script scripts/e03-native-expansion.lisp
```

## Results

The four native trajectories yielded 87,483 proposals for the opening callers. All opening callers still had their authored encoding when selected. Of those proposals, 1,990 could pay the attempt fee and 251 landed on registered sample ranks. Every comparison completed within budget.

| Seed | Fee-funded proposals | Compared | Joint commits | Expansion-only commits | Comparison work |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 101 | 481 | 61 | 46 | 3 | 109,592 |
| 102 | 506 | 64 | 49 | 1 | 114,809 |
| 103 | 507 | 64 | 50 | 5 | 115,831 |
| 104 | 496 | 62 | 45 | 2 | 110,733 |

The 190 joint commits agreed on every root vertex and edge effect. Each callable commit used both helpers and paid six active tokens including the fee. Each matching expansion paid four. All 11 expansion-only commits opened with four or five active tokens, where the callable form returned `:no-energy`. Of the other 50 proposals, 37 returned `:no-match` in both forms and 13 returned `:no-energy` in both forms.

The final matcher states differed in 211 comparisons, including all 190 joint commits. Matched-input agreement on graph effects therefore leaves a source of trajectory divergence from separate matcher draws, in addition to the energy costs. These observations apply to this authored pair and sampled inputs.

Independent replay reconstructed the complete proposal census and verified 502 outcomes on committing copies and all four terminal checksums. The earlier three-arm engineering CSV and the new report each reproduced byte for byte. A read error in the first script attempt occurred before any world advanced.

Local evidence is in `runs/e03-native-expansion-002/report.sexp`, with SHA-256 `f37b5f869c50fb4afdb2ac57a1ded41f5a9747b7789054b08fc4709bc282dc09`.

The 190 joint-commit inputs were used to isolate the contribution of each authored callee with same-length chain shams. [Callee dependence](e03-callee-dependence.md)
