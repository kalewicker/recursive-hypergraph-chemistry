# M6 Stage 1 telemetry results

All six E00–E05 cells completed at seed 101. Observed and unobserved worlds had identical logical state at all 18 sample points, including the PRNG, outcome counts, and recent ribbon events. The independent world loop agreed with each interval's recycled-energy total. The ledgers, incidence, and physical inventories passed all checks. [Fixed replay protocol](telemetry-regression-protocol.md)

| Profile | Attempts per world | Matching samples | Terminal commits |
| --- | ---: | ---: | ---: |
| E00 | 106,496 | 3 | 0 |
| E01 | 106,496 | 3 | 1,320 |
| E02 | 106,496 | 3 | 192 |
| E03 | 106,496 | 3 | 1,426 |
| E04 | 106,496 | 3 | 155 |
| E05 | 106,496 | 3 | 155 |

All 63 engine tests passed. F15 measured physical depth two and a unary-shell fraction of one half in the nested fixture, with zero validated transitions. F16 detected an eight-vertex component with one shared incidence motif. F17 detected three new endpoint motifs after a ring edge was replaced by a three-way edge. Stage 1 leaves behavioral retention and functional depth missing.

The archived pre-observer revision `4a72ab2` also produced identical normal CLI output and byte-identical terminal checkpoints for all six profiles. The new `observe` command reproduced the registered sample files byte for byte.

The registered tree `91a4c93c3a75d2fe926afbc70102d3d1d69e7b27` is preserved in source commit `e9eb42b13668db0b88e7437d36bc2c9723d65842`. Local evidence is in `runs/m6-telemetry-001/`. A separate read of the saved files verified the roster, sample clocks, terminal commit counts, and missing probe metrics. The panel CSV SHA-256 is `4f514d12f90d1a0b13641fe0abd9fbce7f047f1a87a708d406174e1248c58cb0`.

The [run reporter](reporting.md) can import these schema-1 sample streams directly.
