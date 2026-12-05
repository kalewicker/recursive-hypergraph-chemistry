# E03 dependence on the authored callees

Replay all 190 joint-commit proposals from the [matched expansion assay](e03-native-expansion.md). The fixed allocations are 46, 49, 50 and 45 for seeds 101–104. At each proposal verify the opening matcher state, anchor, payer, energy and the two observed callee identities and revisions. Keep the caller, ordered contacts, physical links and resource balances fixed.

Test each callee separately. Rebuild its original chain as a sham. In the corresponding intervention, preserve the chain head and all match guards and replace the action tokens with an immediate successful return padded with further return tokens to the original chain length. The staged call still goes through the original caller and enters the same callable body. The treatment suppresses the callee's actions and their debits. It preserves the physical chain length and the entry guard. Restore the original chain and matcher before the production attempt.

Record the anchor's opening bit and role, the staged terminal outcome, root effects, and pool delta. Score whether suppression blocks the entire event, changes its committed graph effects, or preserves those effects. Report the two callees separately and stratify by opening anchor bit. Verify that both shams reproduce the original call preview and that the native production replay reaches the same four terminal checksums.

Reserve 600,000 work units per seed for reconstruction and staged previews. Keep all assigned proposals and mark unavailable or unfinished interventions. This tests the causal contribution of authored, physically connected callees on their matched inputs. It does not measure retained reuse across evolving callers.

```sh
sbcl --noinform --script scripts/e03-native-expansion.lisp callee-dependence native-expansion.sexp
```

## Results

All 190 contexts completed both interventions and both shams. Every sham reproduced the intact graph effects, resource delta and final matcher state.

| Suppressed callee | Opening anchor bit | Contexts | Outcome | Active tokens spent, including attempt fee |
| --- | ---: | ---: | --- | ---: |
| `SETBIT 1` | 0 | 121 | Entire event returned `:no-match` and rolled back | 1 |
| `SETBIT 1` | 1 | 69 | Committed the intact graph effects | 5 |
| `FLIP` and `SETROLE` | 0 | 121 | Committed with bit one and the opening role | 4 |
| `FLIP` and `SETROLE` | 1 | 69 | Committed with bit one and the opening role | 4 |

The intact call sequence spent six active tokens and finished with bit zero. The first callee supplies bit one to satisfy the second callee's entry guard when the anchor starts at zero. When the bit is already one, the first callee's edit is redundant on these inputs. Suppressing the second callee's actions changed the committed graph effects in every context. Its preserved guard still passed and both calls still committed.

Per-seed probe work ranged from 293,975 to 326,356 of the reserved 600,000 work units. Separate committing replays verified all 760 sham and suppression outcomes and all four native terminal checksums. The earlier expansion report and the new dependence report reproduced byte for byte.

Local evidence is in `runs/e03-callee-dependence-001/report.sexp`, with SHA-256 `721e6f154e45ffc7f0e473046c930a0ad9f13722d4905a28afcbe4cbd3ad6ba2`.

A subsequent fixture tested whether the same physical callee could contribute to two distinct caller programs and measured its material cost. [Shared callee results](e03-shared-callees.md)
