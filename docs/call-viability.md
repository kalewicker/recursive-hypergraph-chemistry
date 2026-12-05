# M5 callable ribbon engineering results

All 12 assigned E03 cells completed 65,536 attempts each. For each of the four seeds, the cache-on and cache-off worlds agreed on outcome, anchor, carrier, scope path, and recycled energy at every attempt. Their final checkpoints were equal after normalizing the stored cache setting. Both resource ledgers and port incidence passed validation at every upkeep boundary in all three arms. [Registered protocol](call-viability-protocol.md)

Each cache setting produced the same call-arm counts below. Each row represents one seed per arm.

| Seed | Call-arm reaction commits | Committed calls | Expanded-arm reaction commits |
| --- | ---: | ---: | ---: |
| 101 | 967 | 754 | 1,194 |
| 102 | 948 | 768 | 1,181 |
| 103 | 961 | 780 | 1,203 |
| 104 | 948 | 756 | 1,174 |

The call arms reached two frames and used 70,190–75,010 matcher checks and 2,832–2,900 VM instructions per cell. The expanded arm reached one frame, with 86,134–88,754 checks and 2,500–2,536 instructions per cell. All cells ended with 380 atoms, 184 edges, 12 shells, and 24 bindings.

F12 produced the same atom bit and role with two calls and their literal expansion. The call event cost 6 U including the attempt fee, 2 U more than expansion. Calls in the panel also make separate match selections, so the two arms can follow different trajectories. The commit counts describe the authored engineering worlds. Retained reuse in E03 and endogenous rule generation in E07 remain open.

The full engine suite passed 55 tests, including rollback, guarded returns, staged code visibility, and shared budget exhaustion. E00, E01, E02, E04, and E05 CLI output matched the pre-M5 implementation. A version-6 E05 checkpoint resumed to the same output, and a version-7 E03 checkpoint with caching disabled matched its uninterrupted run.

## Reproduce

Run the following from the repository root with SBCL. The recorded panel used SBCL 2.6.10.

```sh
sbcl --noinform --script scripts/call-viability.lisp
```

The registered Git tree was `3d2996b4a6afb854a371de06bae9fd751e0a21cb`, preserved in source commit `4ae5065dd40d207e56b42e4135c2d035db30f8b9`. A separate read of the saved CSV verified the assigned roster, attempt counts, and paired summary rows. Local run evidence is in `runs/e03-t1-001/`. The `panel.csv` SHA-256 is `3c6df88ecd1476777d68b57fbbaf2d72dbcb3ef269493749cc27eaf3ac46d4c9`.

A later assay compared the two authored encodings on the same native proposals and measured their graph, energy and matcher-state effects. [Matched proposal assay](e03-native-expansion.md)
