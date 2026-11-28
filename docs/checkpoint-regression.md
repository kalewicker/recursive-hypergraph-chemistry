# M6 checkpoint regression results

All 24 cells passed the F14 checkpoint regression. Each cell reached 65,536 attempts. The previous file preserved the bytes saved at attempt 16,384, and the latest file restored the logical state at 32,768. Resumed and uninterrupted worlds matched every event through the terminal attempt. Both resource ledgers and port incidence passed validation, and all 24 terminal checkpoint pairs were byte-identical. [Registered protocol](checkpoint-regression-protocol.md)

| Profile | Seeds | Paired steps | Terminal reaction commits per seed |
| --- | --- | ---: | --- |
| E00 | 101–104 | 131,072 | 0, 0, 0, 0 |
| E01 | 101–104 | 131,072 | 894, 797, 748, 964 |
| E02 | 101–104 | 131,072 | 162, 163, 178, 173 |
| E03 | 101–104 | 131,072 | 967, 948, 961, 948 |
| E04 | 101–104 | 131,072 | 132, 168, 154, 164 |
| E05 | 101–104 | 131,072 | 132, 168, 153, 154 |
| **Total** | | **786,432** | |

All 57 engine tests passed. The new fixtures cover invalid input and rotation, including a correctly checksummed but malformed destination that leaves the previous checkpoint intact.

For compatibility, seven archived revisions wrote checkpoints using their original CLI. The current CLI loaded each file, wrote a version-7 copy, and advanced both representations by 4,096 attempts. All seven produced equal CLI results and byte-identical terminal files. In-place saves also retained the original checkpoint bytes under `.previous`.

| Format | Writer commit | Profile | Input attempt |
| --- | --- | --- | ---: |
| 1 | `19603b2` | E01 | 8,192 |
| 2 | `786534e` | E01 | 8,192 |
| 3 | `6570a9f` | E01 | 8,192 |
| 4 | `2378390` | E02 | 65,536 |
| 5 | `ba33281` | E04 | 16,384 |
| 6 | `e5200e8` | E05 | 16,384 |
| 7 | `9719957` | E03 | 16,384 |

The registered tree `f767d6d3be7e5d1aeda414e23504593e694cfa56` is preserved in source commit `9deea75b7273a35b310518cf82c256644307a935`. A separate read of the saved files checked the full roster, checkpoint clocks, checksum entries, and terminal byte equality. The local panel evidence is in `runs/m6-checkpoints-001/`. Its `panel.csv` SHA-256 is `d9b0b38c7e7dd865850a4ad234664062fd7227f534be1cdd6c7fac2a7cd7b98f`. Historical writer evidence is in `runs/m6-legacy-002/`.

The regression covers persistence. Immutable observer snapshots, Stage 1 telemetry, and consolidated run reporting remain part of M6.
