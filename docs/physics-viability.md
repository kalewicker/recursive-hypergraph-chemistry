# M4.5 physics viability result

The registered gates passed. **The v0.2 cost table and strict decoder are frozen for the reference configuration.** The reference source ceiling remains 64 U per source per fast epoch. The forgiving decoder remains a comparison arm.

All 12 full B1 cells, both fossil fixtures, and all 384 F23 edit cells completed on SBCL 2.6.10. All three commands exited zero. The run used the source tree `6c26b0a27b664ab8be282268de073624676f8627`, recorded before launch and preserved by commit `ee67a15`. The [registered protocol](physics-viability-protocol.md) gives the fixed conditions, stopping points, and gate rules.

## Seed survival and resource use

Every original S7 and S8 carrier in the four default-rate worlds retained its original ribbon and both bindings at every recorded epoch through epoch 21. That is 128 of 128 registered lean carriers. The full nine-rule cohort had 128–142 intact ribbons per default world at the end. The half-rate arm preserved all 144 ribbons in every seed and had 2,831–3,901 commits. The default produced 5,060–6,675 commits. At twice the source ceiling, three worlds lost lean ribbons. The first losses were at epochs 17, 18, and 20.

| Source rate | Seed | Lean intact | First lean loss | B1 shells alive | B1 intact | Decodable | Commits | No energy | Recycled U | Burned U |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 32 | 201 | 32 | — | 144 | 144 | 96 | 3,901 | 302,593 | 172,032 | 115,791 |
| 32 | 202 | 32 | — | 144 | 144 | 96 | 2,831 | 317,876 | 171,936 | 97,422 |
| 32 | 203 | 32 | — | 144 | 144 | 96 | 3,630 | 308,908 | 171,828 | 107,901 |
| 32 | 204 | 32 | — | 144 | 144 | 96 | 3,452 | 307,034 | 172,026 | 110,552 |
| 64 | 201 | 32 | — | 144 | 142 | 94 | 6,675 | 250,384 | 266,915 | 174,490 |
| 64 | 202 | 32 | — | 134 | 128 | 87 | 5,060 | 282,445 | 231,216 | 138,236 |
| 64 | 203 | 32 | — | 136 | 128 | 87 | 5,883 | 265,575 | 249,092 | 156,156 |
| 64 | 204 | 32 | — | 139 | 131 | 89 | 6,209 | 259,044 | 256,404 | 164,960 |
| 128 | 201 | 32 | — | 139 | 131 | 88 | 6,507 | 239,272 | 277,569 | 185,081 |
| 128 | 202 | 30 | 20 | 133 | 115 | 78 | 5,635 | 267,175 | 247,155 | 154,104 |
| 128 | 203 | 27 | 18 | 130 | 103 | 75 | 5,976 | 256,682 | 257,347 | 164,032 |
| 128 | 204 | 28 | 17 | 131 | 115 | 79 | 6,375 | 249,510 | 266,421 | 174,013 |

All seed rows report attempt 344,064. At the default rate the sources recycled 231,216–266,915 U of the theoretical 344,064 U maximum per world. Between 72.8% and 82.1% of all default attempts ended with insufficient energy. The survival gate establishes physical persistence of the lean cohort under the fixed opcode and mutation policy. It leaves the causes of individual carrier losses and the viability of a world with active feeding, code editing, or new compartments open.

## Fossil fixtures

The 40-edge shell drew exactly 32 U through its two pores before the first payment and logged 11 missed upkeep payments. It dissolved at epoch four. All 41 atoms and 35 links remained in the parent; five links were lost. The sealed shell received no active energy. It was present through epoch three and dissolved at epoch four with all 11 atoms retained and all ten links removed. Both fixtures recorded zero reaction commits and sustained ledger balance through epoch eight.

## Decoder viability

F23 reproduced the earlier assay exactly. Of 383 byte-changing committed edits, strict decoded 73 (19.1%) and forgiving decoded 345 (90.1%). Both S7 and S8 had executable edits under each mode. The registered rule retains strict because its pooled fraction is above the 2% switch threshold. These are authored edit cases. The population test still needs the registered behavioral and retention probes.

## Evidence and verification

The 264 seed records and 18 fossil records include initialization and every registered upkeep boundary. The runner verified incidence and the world ledgers at each boundary. The independent verifier reconstructed all source and seed placements from SplitMix64, checked both balances and the recycling ceiling, and evaluated the gates from the saved CSV data. It rejected a test copy with a missing terminal row and another with corrupted initial matter.

The original outputs, registration, process statuses, and independent audit are preserved locally under `runs/m45-001/`. To verify that evidence, run `python3 scripts/verify-physics-viability.py runs/m45-001` from the repository root.

| Evidence file | SHA-256 |
|---|---|
| `seeds.csv` | `a85e3e12790971d8d99ebc0c9ebcc010b2b925fa845cc2e59b10b716d0b34fce` |
| `fossils.csv` | `62f7099bce6b3558751a28cf4b875e8caa80ac8fbc6792c346188d21636b1e09` |
| `f23.csv` | `c22ff635db690c2c44665fbca56f1388f77ff4c614ee444629c2616d12394d5d` |
