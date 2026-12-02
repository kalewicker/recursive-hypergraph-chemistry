# M7 probe work calibration results

The fixed calibration requested a reservation of 1,830,000 units in both cases. The shorter reference denied the panel before setup. The longer reference admitted all 16 fixture observations and completed all 8,192 scheduled probe attempts without reaching any job ceiling. [Fixed protocol and meter schema](probe-work-protocol.md)

| Production reference attempts | Measured production units | Quarter-work cap | Probe units spent | Observation rows | Budget remaining |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 262,144 | 1,766,597 | 441,649 | 0 | 0 | 441,649 |
| 8,388,608 | 10,343,972 | 2,585,993 | 1,518,867 | 16 | 1,067,126 |

Shared setup cost 69,476 units. Across setup and the 14 jobs, checkpoint input accounted for 25,396 units and state scans and copies accounted for 1,341,626 units. State work includes extraction, clone reconstruction, and validation. Most of the additional work in the longer production reference came from scheduled ticks. This calibration establishes accounting and admission behavior for the authored fixture. Feasibility on a production T2 budget remains open.

All 77 tests passed. Metered and unmetered E05 runs produced equal checkpoint state through upkeep. E00–E05 unmetered checkpoint bytes also matched the archived telemetry regression. The exhaustion fixture verified that a partial panel keeps its completed rows and charges the work already used. A separate CSV audit checked the schema, roster, category sums, every job ceiling, budget settlement, and the unchanged input checkpoint.

The registered tree `2d52c20e47ce2bf075964bd9cf7fdfe3086720d9` is preserved in source commit `c121627d5e81b63b4d84d6c060dd2bf9068a2831`. Local evidence is in `runs/m7-probe-work-001/`. The work CSV SHA-256 is `64fce9f4af62943ac6915d553ae826e04cd21f456f42f68a07519b29951e72d3`.
