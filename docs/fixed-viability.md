# M2 fixed-rule viability check

Run the preassigned panel with `sbcl --noinform --script scripts/fixed-viability.lisp`. Each row reports cumulative state at an upkeep boundary. Every boundary must pass the incidence and conservation validator and have exactly the expected number of recorded attempts. Keep each of the 20 assigned cells in the denominator. A fatal assertion stops the script and identifies an incomplete panel through its missing rows. The protocol has no retries or tuning.

| Arm | Seeds | Attempts per seed | Intervention |
|---|---|---:|---|
| E00 empty | 101, 102, 103, 104 | 65,536 | Empty world |
| E01 fixed | 101, 102, 103, 104 | 131,072 | S1 and S2, upkeep, four heterogeneous sources |
| E01 no upkeep | 101, 102, 103, 104 | 131,072 | Upkeep disabled, fast resource epochs still active |
| E01 B0 | 101, 102, 103, 104 | 131,072 | No supplied carriers, their matter remains inactive |
| E01 uniform | 101, 102, 103, 104 | 131,072 | Sixteen sources at 16 U per fast epoch, matching the baseline recycling ceiling of 256 U |

The E01 arms share the 256-ordinary-atom initializer, energy inventory, finite matter, and rule-placement coordinates. Measure the number of live shells, bindings and links lost, and commits added during epochs 5–8 per seed. The engineering checks require an exact terminal count, balanced worlds, and zero reaction commits in E00 and B0. No viability threshold is inferred from this screen. The mobility comparison needs M3. The full B1 survival test beyond 20 upkeep epochs is planned for M4.5.

## Results

All 20 cells reached their assigned terminal attempt and passed conservation and incidence checks at all 164 recorded states, including initialization. E00 and B0 recorded zero commits in all four worlds. Table values for the other arms are taken at epoch 8. Late commits are the difference between cumulative commits at epochs 8 and 4.

| Arm | Seed | Live shells | Bindings lost | Ribbon links lost | Root edges lost | Total commits | Late commits |
|---|---:|---:|---:|---:|---:|---:|---:|
| Fixed | 101 | 8 | 0 | 0 | 76 | 1,582 | 688 |
| Fixed | 102 | 8 | 0 | 0 | 73 | 1,252 | 455 |
| Fixed | 103 | 8 | 0 | 0 | 74 | 1,238 | 490 |
| Fixed | 104 | 8 | 0 | 0 | 74 | 1,612 | 648 |
| No upkeep | 101 | 8 | 0 | 0 | 0 | 1,774 | 801 |
| No upkeep | 102 | 8 | 0 | 0 | 0 | 1,520 | 672 |
| No upkeep | 103 | 8 | 0 | 0 | 0 | 1,356 | 560 |
| No upkeep | 104 | 8 | 0 | 0 | 0 | 1,825 | 787 |
| Uniform | 101 | 4 | 8 | 0 | 13 | 1,418 | 639 |
| Uniform | 102 | 4 | 8 | 0 | 17 | 1,304 | 647 |
| Uniform | 103 | 4 | 8 | 0 | 16 | 1,309 | 639 |
| Uniform | 104 | 4 | 8 | 0 | 14 | 1,450 | 673 |

The fixed arm sustained commits through epochs 5–8 on all four seeds and maintained all supplied carriers. The uniform arm lost half of its carriers on every seed and continued to execute. The matched recycling ceiling constrains potential income. Local source placement, realized recycling, and competing expenditures still affect what reaches each carrier. In the fixed arm, 124,257–124,644 attempts per seed ran out of energy before matching, about 95% of the horizon. These are outcomes of two authored rules on four seeds. The panel measures execution, retention of supplied carriers, and resource pressure over eight upkeep epochs. Tests of new behavior and longer-term physical viability have separate milestones.
