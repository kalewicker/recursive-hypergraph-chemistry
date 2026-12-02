# M7 native relay readouts

The in-situ probe measures three effects on a fork of the native world.

| Readout | Measurement |
| --- | --- |
| Local energy | Gross committed paid active energy into and out of the nominated root patch's pool, with source recycling counted separately. Opening and closing active balances provide stock context. |
| Neighboring graph persistence | Opening, closing, and retained root vertices and edges in the patch and its cardinal neighbors. Vertices use slot and generation. Edges use slot, generation, and sorted endpoint identities and ports, with all endpoints inside the neighborhood. |
| Local reaction diversity | Number of distinct canonical signatures among committed top-level reactions. A root reaction is attributed to its paying patch. An interior reaction is attributed to the top-level owner's patch before the commit. |

Transfer counters publish on commit. The signature uses the executing program and the actor's header before publication. Graph persistence compares the two endpoints of the trial. Intermediate changes require event history. Scheduled measurement starts after the external pulse. These opt-in measurements are charged as readouts when a logical work meter is active.

## Authored reference effect

The native variant of the F18 checkpoint extends the output ribbon with a paid 8-unit transfer from the outer shell into patch 0 immediately before its bit-one output. An exterior ribbon responds to that output by removing the edge between outer P1 and a primitive in neighboring patch 1. The existing background ribbon in patch 2 continues to run.

The intact and sham pulse arms should each emit, transfer 8 units into patch 0, and remove the one opening neighborhood edge. All three opening root vertices should persist. Five local rule signatures should commit once each. The partitioned pulse arm should run only the ingress reaction in patch 0, preserve the edge, and transfer zero units. Every no-stimulus arm should show zero local commits, zero paid energy flow, and complete graph retention while nonlocal activity continues. The 512-attempt window is shorter than a resource epoch, so recycling should be zero.

## Fixed holdout

Run seeds 118–121 in native mode, using intact, partitioned, and sham arms with pulse and no-stimulus conditions. Run all 24 cells for 512 attempts, with 12,288 scheduled attempts reserved in advance. Require every cell to complete and every pulse injection to commit. Check the exact expected readouts above, retain all rows, and use no retries or extensions. Report paired differences and latencies. Verify the source checkpoint bytes before and after the panel.

```sh
mkdir -p runs/m7-relay-native-001
sbcl --noinform --script scripts/f18-relay.lisp prepare-native runs/m7-relay-native-001/fixture.sexp
sbcl --noinform --script scripts/f18-relay.lisp run-native runs/m7-relay-native-001/fixture.sexp
```

This is a fixed authored calibration of the native readout. The acceptance values come from the programmed changes. Retention, functional transitions, and production screening require separate evidence.
