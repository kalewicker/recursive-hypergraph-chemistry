# Relay response classes

`classify-response` reads the CSV produced by `f18-relay.lisp run` and writes one schema-1 S-expression. It scores the registered trials from disk. It launches no probes or checkpoint forks.

```sh
sbcl --noinform --script scripts/f18-relay.lisp classify-response \
  runs/m7-relay-001/panel.csv 105,106 107,108 256
```

The final arguments declare the discovery seeds, the confirmation seeds, and the scheduled attempts per trial. Each block needs at least two distinct seeds. The blocks are disjoint. Every seed is assigned isolated and in-situ modes, intact, partitioned, and sham arms, and no-stimulus and pulse trials. A completed pulse trial must have a successful stimulus send. A bit-one response must have a first-hit attempt within the declared horizon.

## Response class and controls

The class is the intact bit-one response by the registered horizon, in this order.

| Index | Mode | Input |
| --- | --- | --- |
| 1 | Isolated | None |
| 2 | Isolated | Pulse |
| 3 | In situ | None |
| 4 | In situ | Pulse |

`:reproduced` means every intact trial in both blocks is complete and the vectors match exactly. A known conflict is `:disagreement`. With incomplete evidence and no known conflict, repeatability is `:indeterminate`. Latencies are checked for validity and excluded from the class.

The route contrast is scored separately. Intact and sham pulses must emit in both modes. Partitioned pulses and all no-stimulus trials must stay quiet. A known violation refutes the contrast even if other trials are missing. Otherwise the contrast requires the full roster for support. The report carries planned, complete, incomplete, and missing counts, plus the affected cell keys. Duplicate or unexpected cells and contradictory completed records make the input invalid.

## Calibration

Reanalysis of the existing 48-cell authored panel recovered `(0 1 0 1)` across the two seed blocks and supported the route contrast. Dropping one intact pulse row kept all 48 planned cells in the denominator and made class confirmation indeterminate. The original CSV was preserved, and the existing `run` command reproduced it byte for byte. [Original probe calibration](relay-probe-results.md)

The seed split reuses an archived calibration panel. The class is specific to these stimuli, readout, and horizon. Novelty against an authored baseline, 20-upkeep-epoch behavioral retention, and effective functional depth remain unassessed.
