# M7 native relay readout results

All 24 held-out cells completed their 512-attempt windows and matched the expected measurements. Each intact or sham pulse delivered 8 units of paid active energy into patch 0, removed the nominated neighboring edge, and committed five distinct local rules. Each partitioned pulse committed only the ingress rule, with zero paid energy flow and the edge preserved. Every no-stimulus cell had zero local commits and retained the opening graph. Each cell had 43–63 nonlocal commits. [Fixed protocol](relay-native-protocol.md)

| Seed | Intact and sham first output, attempts | Intact minus partitioned paid inflow | Intact minus partitioned retained edges | Intact minus partitioned local rule signatures | Intact minus partitioned closing active stock |
| --- | ---: | ---: | ---: | ---: | ---: |
| 118 | 217 | 8 | −1 | 4 | 12 |
| 119 | 84 | 8 | −1 | 4 | 7 |
| 120 | 74 | 8 | −1 | 4 | 6 |
| 121 | 65 | 8 | −1 | 4 | 12 |

All three opening root vertices persisted in every cell. The closing active-stock contrast varied across pairs because it also reflects spent attempt fees and reaction costs. Gross paid inflow recovered the programmed 8-unit transfer in every pair.

All 80 tests passed. The tests covered cross-patch attribution, rollback, source recycling, reused edge slots, and equality of relay outcomes with and without the readout. The E00–E05 checkpoints and the two earlier relay builders matched their archived bytes. An independent CSV audit verified the full roster, exact expected effects, and unchanged read-only source checkpoint.

The registered tree `c6dd7764017b1114492f04b8307970700275fca6` is preserved in source commit `8f7e1fedfbaedc704eb17039f60eb2c989ee3025`. Local evidence is in `runs/m7-relay-native-001/`. The panel CSV SHA-256 is `10144571d340947c455bade8ad98bc4ba8f9623bfba1fbf8e7b5e0432f54b929`.
