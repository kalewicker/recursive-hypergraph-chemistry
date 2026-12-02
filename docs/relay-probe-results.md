# M7 relay probe calibration results

All 48 held-out cells completed within the assigned 12,288 scheduled attempts. All 16 intact or sham pulse cells emitted a bit one at the outer output. None of the 32 partitioned pulse or no-stimulus cells emitted. All 24 scheduled pulse sends committed. [Fixed holdout protocol](relay-probe-protocol.md)

| Seed | Isolated first output, attempts | In-situ first output, attempts |
| --- | ---: | ---: |
| 105 | 67 | 225 |
| 106 | 58 | 40 |
| 107 | 85 | 77 |
| 108 | 28 | 158 |

Intact and sham latencies were identical within every seed and mode. All positive cells committed three scheduled membrane sends. The panel recorded 1,066 VM instructions. The current matcher counter reported zero candidate checks for these binder-free programs. Both counters omit parts of the probe's total work.

The fixture tests verified that the interventions changed only the assigned binding direction before the pulse. They also checked resource and graph preservation during extraction, deterministic replay on a development seed, and rejection when the budget could fund fewer than all assigned cells. All 70 tests passed. A separate CSV audit matched the fixed roster and verified that the read-only fixture checkpoint's SHA-256 stayed unchanged.

The registered tree `a1e0ed4fbfa6e5a33b653d7b59bd8536e47b9807` is preserved in source commit `333449d804bbbe8b6bcfe46a22fe6a2fc86d9286`. Local evidence is in `runs/m7-relay-001/`. The panel CSV SHA-256 is `2f4d4b05c474d281783afd4fb025f756f5cad5cc938c2c1d1bae473269219ef0`.

The measured effect establishes dependence on one outward route in an authored relay. Full F18 validation still requires the remaining interventions, child-union comparisons, and calibrated work accounting for Stage 2.
