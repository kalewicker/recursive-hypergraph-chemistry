# M7 matched relay control results

All 96 held-out cells completed within the assigned 49,152 scheduled attempts. All 24 intact, sham, and matched-ablation pulse cells emitted at the outer output. The 72 remaining cells produced zero outputs, and every pulse injection committed. [Fixed protocol](relay-controls-protocol.md)

| Seed | Same-size peer ablated, slot and generation | Isolated first output, attempts | In-situ first output, attempts |
| --- | --- | ---: | ---: |
| 109 | 1, 2 | 138 | 133 |
| 110 | 4, 1 | 86 | 167 |
| 111 | 4, 1 | 91 | 63 |
| 112 | 4, 1 | 152 | 91 |

Within each mode and seed, the intact, sham, and matched-ablated arms had identical first-output times. Each positive cell made three scheduled membrane sends. Each shuffled pulse cell made two membrane sends and reached the unused inner exterior slot. Each partitioned or relevant-rule-ablated pulse cell made only the first scheduled membrane send.

All 73 tests passed. The fixture tests confirmed that reversing the shuffle or restoring the ablated header recovers the exact intact state, and that ablated ribbons remain eligible for scheduler selection. The original fixture still produces the same checkpoint bytes. A separate CSV audit checked the roster, outcome and work-count bounds, both selected peer identities using an independent SplitMix64 calculation, and the unchanged read-only checkpoint hash.

The registered tree `2a983ba5dadc5d01370f258f3ba979c659743b9e` is preserved in source commit `28475660f012d0679003869ccf10bb8d7d049885`. Local evidence is in `runs/m7-relay-controls-001/`. The panel CSV SHA-256 is `825cc2a704e28f9ebb29236ea5ad51489c683cec146328cddc6c988ddee7fa22`.

The result establishes dependence on a particular binding assignment and inner ribbon in this authored relay. The next F18 controls are flattening and child-union comparisons. Retention and production work admission remain open.
