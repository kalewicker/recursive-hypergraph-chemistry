# E02 binder insertion on fresh seeds

Run seed pairs 103, 104, 105 and 106 from the E02 B1 initializer. Each pair opens from matching initial images with ribbon edits enabled in one arm and frozen in the other. Run all eight arms through 24 upkeep epochs, covering 393,216 attempts per arm. Track all four generation-qualified `S2-BOND` carriers in each arm. The roster and horizon are fixed before execution.

Admit a carrier only when a committed endogenous `COPY-SLICE` during the first four epochs changes its intact `S2-BOND` encoding by inserting exactly byte `2` immediately after the head. Verify the target identity and versions and require a single target event in that attempt. The donor and actor can vary. This is the same transition observed in the [seed 102 origin assay](e02-edge-origin.md). Record every event on the tracked instances through epoch 24, including late and nonqualifying changes. The first qualifying event per carrier starts a fixed follow-up of 327,680 attempts.

At the follow-up deadline classify the intact byte string as the original one-copy form, the exact two-copy extension, another form, or unavailable. Record the first departure from either copied form during follow-up. Census native proposals routed to each admitted carrier during follow-up. Record how many opened with either copied form, and how many of those had at least one free matter unit and four active tokens. Count native commits of those two exact forms, which each specify a single edge addition. These counts measure opportunities and observed edge additions. They do not compare partner preferences across worlds.

Audit that the frozen arms generated zero endogenous ribbon events and retained only initialization signatures at upkeep boundaries. Keep both arms in every denominator and preserve terminal checksums and production work. This is a mechanism recurrence and assay feasibility check. It does not test the broader E02 novelty endpoint.

```sh
sbcl --noinform --script scripts/e02-binder-recurrence.lisp
```

## Results

All eight arms completed. None of the 16 editable `S2-BOND` carriers qualified by epoch 4, and neither exact copied form appeared on those carriers through epoch 24. The editable arms recorded 29 early copy events and 31 total events on the tracked carriers. The event census shows that copies were occurring even though the particular binder insertion did not recur.

| Seed | Early copy events on tracked editable carriers | All events on tracked editable carriers | Editable endogenous ribbon events, all carriers | Admitted carriers |
| ---: | ---: | ---: | ---: | ---: |
| 103 | 6 | 6 | 376 | 0 |
| 104 | 11 | 12 | 256 | 0 |
| 105 | 6 | 7 | 394 | 0 |
| 106 | 6 | 6 | 90 | 0 |

All four frozen arms passed the continuous event and boundary signature checks. There were zero admitted carriers and consequently zero behavioral follow-ups on the fresh seeds. The result is specific to the registered insertion on the opening `S2-BOND` carriers in this four-seed panel.

An independent lineage replay verified all 31 tracked events and all eight terminal checksums. In a separate positive control, the admission code recovered the known seed 102 event at attempt 483 and detected its two-copy extension at the follow-up deadline. The fresh-seed report reproduced byte for byte.

Local evidence is in `runs/e02-binder-recurrence-001/report.sexp`, with SHA-256 `f06bfd9d6d7918b2eb2557a8e5d812b0a389768da9eb7d27741a961b7908088c`.

The 29 early copies were subsequently screened for alternate executable routes to the same matching mechanism. [Copy screen results](e02-binder-copy-screen.md)
