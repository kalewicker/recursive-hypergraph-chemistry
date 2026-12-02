# M7 relay shuffle and rule ablation

Extend the authored two-level relay with two ordinary, same-scope 12-token ribbons whose triggers are inner primitive P0 and P3. Neither port receives the pulse in this panel. This fixture gives patch 0 another 80 units of initial matter for the extra construction. The original fixture remains available through the original commands. [Relay calibration protocol](relay-probe-protocol.md)

The intact, partitioned, and unused-port sham arms retain their original definitions. Add three arms.

| Arm | Change to the probe clone |
| --- | --- |
| Shuffled | Swap the targets of inner shell P1 and P2. The two slots keep their permissions and maintenance state. All edge endpoints and the set of reserved interior ports remain fixed. |
| Rule-ablated | Set the first token of the nominated inner relay ribbon to zero. Both decoder modes reject the header, while its shell, length, ID, ports, bonds, and scheduler eligibility remain in place. |
| Matched-ablated | Apply the same edit to one of the two other decodable 12-token ribbons in the same scope. Select uniformly in ascending slot order from a separate PRNG stream derived from the replica seed. Reuse that selection in both modes and both stimulus conditions. |

Each arm opens with the same energy and matter as its intact clone in that mode. The scheduler can still choose an ablated ribbon and charge the attempt fee. One fixed local permutation tests dependence on the binding assignment.

## Fixed holdout

Use seeds 109–112 in both isolated and in-situ modes, with all six arms and both stimulus conditions. The extra eligible ribbons add competition for the inner relay, so this fixture uses a 512-attempt window. Reserve 49,152 scheduled attempts before launch for all 96 cells. Require completion and successful pulse injection in every assigned pulse cell. Keep every terminal row, with no extension or retries.

Require a bit-one output by the cutoff in all 24 intact, sham, or matched-ablated pulse cells. Require zero outputs in the 72 remaining cells, comprising each no-stimulus cell and the partitioned, shuffled, and relevant-rule-ablated pulse cells. Report first-output latency and the selected ablation slot and generation. Compare intact and sham timing and report any matched-ablation timing differences. This window tests one authored capability. Flattening, child-union comparisons, retention, and calibrated total work remain open.

```sh
mkdir -p runs/m7-relay-controls-001
sbcl --noinform --script scripts/f18-relay.lisp prepare-controls runs/m7-relay-controls-001/fixture.sexp
sbcl --noinform --script scripts/f18-relay.lisp run-controls runs/m7-relay-controls-001/fixture.sexp
```
