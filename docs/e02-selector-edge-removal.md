# E02 copy length after selector edge removal

Use the seven events that copied `(2 6)` in the [fresh-seed copy screen](e02-binder-copy-screen.md). Replay each source attempt from the matching E02 initializer, and use its opening world for two private interventions. Keep the original attempt and all four terminal checksums from the recurrence run.

| Seed | Attempts |
| ---: | --- |
| 103 | 42, 169 |
| 104 | 159, 187 |
| 106 | 102, 255, 340 |

In one fork, pay to delete the selector's lone incident edge. In the sham, pay to delete the lowest-slot edge with the same owner and a payer-local endpoint, provided it touches none of the actor, anchor, donor, target or selector. Use the original copy payer for both deletions. Record unavailable shams or failed deletions. Verify the payer and owner balances match after the two deletions. Run the original scheduler step on both forks with the same PRNG state. Confirm the proposal, donor, recipient, selector, start and insertion position before attributing a difference to copy length.

Record the selector degree, copied length and bytes, paid outcome, decoded signature, and whether the recipient acquired the exact one-copy `S2-BOND` encoding. Score executable rescue relative to the original and the sham. Preserve changes to the proposed copy or unstarted comparisons. The fixed denominator is seven matched contexts. Cap clone reconstruction, deletions, trial steps and validation at 5,000,000 work units. Opening snapshots and unmodified replays are outside this cap. This is an intervention at known checkpoints. It leaves spontaneous production and persistence of rescued rules unmeasured.

```sh
sbcl --noinform --script scripts/e02-selector-edge-removal.lisp recurrence.sexp copy-screen.sexp
```

## Results

Deleting the selector edge changed the degree from one to zero and shortened all seven copies from `(2 6)` to `(2)`. Each sham retained degree one and copied `(2 6)`. All 14 interventions completed, with matched pre-copy balances and the same scheduler proposal, donor, recipient, selector, start, and insertion position as the original attempt.

| Recipient before the copy | Contexts | Executable after selector cut | Executable after sham |
| --- | ---: | ---: | ---: |
| Intact `S2-BOND` | 3 | 3 | 0 |
| Already inert | 4 | 0 | 0 |

All three rescued carriers acquired the exact one-copy encoding previously observed on seed 102. The successful rescues occurred on seed 103 at attempt 42, seed 104 at attempt 187, and seed 106 at attempt 102. Both the sham and native copies failed strict decoding in all seven contexts. Removing the edge changed how much syntax was copied. It did not repair defects already present in the other four recipients.

Each deletion cost two active tokens, including its attempt fee, and released one matter unit to the edge owner. Each one-byte copy cost two matter units and five active tokens including its own fee. The paired trials used 2,675,869 of 5,000,000 work units. Independent replay verified all 14 deletion-and-copy branches, the three rescues, and the four native checksums. The report reproduced byte for byte.

Local evidence is in `runs/e02-selector-edge-removal-001/report.sexp`, with SHA-256 `0a0d5bc86c94d51e810277b99348827bdea758bcbf9bcd8c99b0248dd37f52de`.

The three rescued branches and their shams were followed for 20 upkeep epochs with unchanged native scheduling. [Retention results](e02-rescued-rule-retention.md)
