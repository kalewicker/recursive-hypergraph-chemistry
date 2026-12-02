# M7 relay flattening and independent children

Use the same expanded F18 checkpoint as the matched-control panel. The whole-relay comparisons run in isolated and native modes.

| Arm | Preparation and readout |
| --- | --- |
| Intact | Drive the outer shell's input at P0. Read the bit at outer P1. |
| Flattened | Bond passive stubs to outer P0 and P1, then release the outer shell with flag zero. The release migrates its direct children and bridge edge and reconnects the stubs to the original binding targets. Drive and read the stubs. |
| Severed union | Use the flattened geometry and delete the bridge edge between the input and output branches. Keep the two branches co-resident with their common pool and scheduler. Drive and read the same stubs. |

The flattening intervention retains the inner shell. It merges the released shell's pool into the parent, recycles the outer shell and bindings, and uses its reserve matter for the two stubs and their edges. It carries the same total opening matter, active energy, and spent energy as its intact counterpart. Setup construction fees are reversed before the trial. Allocation across pools, scheduler opportunities, and the unused outer P3 access can change with the geometry. Each test pulse uses one ordinary paid send.

The independent child trials project the severed isolated arena into two physically separate worlds. The input branch retains the inner shell, ingress and bridge ribbons, and input stub. The output branch retains the sibling primitive, its emitter ribbon, and the output stub. Each keeps its local edges and mailboxes. The merged patch's inactive matter, active energy, and spent energy are divided in half, with odd remainders going to the output branch. An extra input stub for the output branch spends that branch's matter. Opening totals across the two arenas match the severed isolated arena.

The input child gets the parent pulse through the original input stub, with readout at inner P1. The output child is tested without a pulse and with a direct local pulse at the sibling's P1. The local challenge measures the output branch's capacity to emit when driven. It bypasses the parent input. No signal transfers between worlds.

## Fixed panel

Use seeds 113–116 and 512 attempts per cell. The roster contains 48 whole-relay cells across both modes, all three arms, and pulse or no stimulus. It also contains 16 isolated child cells across both children and their two stimulus conditions. Reserve 32,768 scheduled attempts before launch, retain every terminal row, and require complete cells and successful pulse injections.

Require a first bit-one output for all 16 intact pulse and child challenge cells. Require zero outputs for the 40 no-stimulus or severed-union pulse cells. Treat the eight flattened pulse outcomes as diagnostic and report their latencies wherever they respond. Confirm the opening-resource totals for the whole-relay arms in each mode and the summed budgets of both independent children. Check the input checkpoint remains byte-identical. This bounded panel uses an authored relay and an interface endpoint. The attempt budget covers its scheduled work. Production work admission and retention remain separate milestones.

```sh
mkdir -p runs/m7-relay-structure-001
sbcl --noinform --script scripts/f18-relay.lisp prepare-controls runs/m7-relay-structure-001/fixture.sexp
sbcl --noinform --script scripts/f18-relay.lisp run-structure runs/m7-relay-structure-001/fixture.sexp
```
