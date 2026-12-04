# E02 screen of alternate bond-rule copy events

Use all 29 early target events from the editable seed 103–106 arms of the [binder recurrence run](e02-binder-recurrence.md). Each event was recorded on an opening `S2-BOND` carrier by attempt 65,536. Use the saved target bytes immediately before and after each event. Recover the inserted bytes from the recorded insertion cursor and length, and verify that splicing them back into the opening chain reproduces the closing chain. Preserve any unavailable or ambiguous transition in the denominator.

Decode the before and after chains under the strict E02 feature settings. An eligible alternate route must change the executable signature while retaining the original `OP_ADD_EDGE V1:0 V2:0` action and the two original port-vacancy guards. The decoded rule must also bind at least one additional register unused by those guards and the action. This criterion covers different binder classes and different copied bytes. Record all outcomes, including decoder rejection, a different action, changed guards, an unchanged signature, and a bond rule without an unused binder.

Record whether the inserted slice contains byte `2`, its insertion position, and the verified source carrier identity. Use the two known seed 102 insertions as positive controls for the classification. The controls are outside the 29-event denominator. A decoded candidate would still require native partner-choice testing. This is a screen of the existing event roster with no additional simulation worlds and no change to the exact-insertion result.

```sh
sbcl --noinform --script scripts/e02-binder-recurrence.lisp > recurrence.sexp
sbcl --noinform --script scripts/e02-binder-copy-screen.lisp recurrence.sexp
```

## Results

All 29 recorded transitions reconstructed exactly, and all 29 closing chains failed strict E02 decoding. Thirteen target chains were executable before the copy and 16 were already inert. Neither the exact insertion nor an alternate decoded binder candidate qualified. Both seed 102 positive controls passed the screen.

| Copied slice, decimal bytes | Events |
| --- | ---: |
| `(66 6)` | 11 |
| `(2 6)` | 7 |
| `(64 6)` | 6 |
| `(0 6)` | 3 |
| `(3 10)` | 2 |

Every selector had degree one in the replay. The copy instruction therefore took a two-byte slice each time. The seven events that copied the desired binder byte `2` also copied byte `6`, the edge-test opcode. The next token in each recipient could not serve as that opcode's first vertex operand. Those copies never produced an executable bond rule. The exact seed 102 mechanism had used a one-byte slice.

Independent replays verified all 29 donor slices, the closing chains, and the paid cost of four matter units and seven active tokens per attempt, including the attempt fee. All four editable trajectories reproduced their terminal checksums. The screen report reproduced byte for byte. No outcome here measures partner choice on the fresh seeds.

Local evidence is in `runs/e02-binder-copy-screen-001/report.sexp`, with SHA-256 `9218da7a76805286527b39bfff4dab23fafc0ebc668046976cd337e3310e729b`.

A paired edge-deletion test checked whether all seven `(2 6)` copies could produce a shorter, executable chain. [Selector edge-removal results](e02-selector-edge-removal.md)
