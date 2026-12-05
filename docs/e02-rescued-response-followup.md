# Follow-up of rescued E02 edge responses

Use all seven edge responses from the [rescued partner-choice assay](e02-rescued-partner-support.md). Recreate the original selector-cut branches for seeds 103 and 106. At each follow-up, use the checkpoint immediately before the attempt 327,680 attempts after the native edge commit. This is the same position within an upkeep epoch, 20 epochs later.

| Seed | Source attempt | Native partner | Follow-up attempt |
| ---: | ---: | --- | ---: |
| 103 | 133 | `(77 1)` | 327,813 |
| 106 | 448 | `(145 1)` | 328,128 |
| 106 | 645 | `(172 1)` | 328,325 |
| 106 | 49,153 | `(147 1)` | 376,833 |
| 106 | 57,401 | `(152 1)` | 385,081 |
| 106 | 73,788 | `(99 1)` | 401,468 |
| 106 | 139,402 | `(100 1)` | 467,082 |

Require the exact one-copy encoding on the same generation-qualified carrier and the original generation-qualified anchor in the original payer patch. The original carrier must still be eligible to execute there. Accept both primitive and carrier anchors, as the native root scheduler does. Record unavailable inputs. On a private copy of each available checkpoint, enumerate the live and `S2-BOND` partner choices with the usual matcher limits and current ordered contacts. Use the original generation-qualified partner as the target. Report whether the exact edge is reachable and whether the earlier concentration pattern recurs, including when a different partner dominates.

Test both the current resource balances and a resource-supported condition. In the latter, recycle enough of the payer's spent tokens to reach four active tokens if needed. If needed, transfer one free matter unit from the lowest-indexed positive-matter patch outside the payer's contact neighborhood. Keep resource-unavailable branches and validate conservation. Add no other intervention. These are forced attempts with the saved actor and anchor. The production scheduler remains unchanged and is replayed independently through the last assigned checkpoint.

Use a 3,000,000-work cap for private branch setup, checkpoint cloning and paired probes. Replay production outside that cap. Preserve all seven assigned outcomes. Executable retention, conditional response with supplied resources, and spontaneous late expression are distinct endpoints.

```sh
sbcl --noinform --script scripts/e02-selector-edge-removal.lisp response-followup selector-removal.sexp partner-support.sexp
```

## Results

Neither rule staged a fresh copy of any original edge at follow-up. The seed 103 recipient was inert. The seed 106 recipient still had the exact one-copy encoding at all six checkpoints, and its original anchors were all available. Neither encoding formed an edge at native balances.

Five of the six available anchors already had an edge at port zero. Both encodings returned `:no-match` there after resource support, as the vacancy guard requires. At the other checkpoint, follow-up attempt 328,325, recycling four active tokens was enough for both rules to stage edges. The rescued rule chose `(161 1)` on all eight matches. `S2-BOND` reached that partner on one of eight. The original partner `(172 1)` was outside both native-limit match lists. This is one late repeat of the concentration pattern with supplied energy and a different endpoint.

The first report used a primitive-only anchor check and incorrectly excluded four carrier anchors. The corrected run kept the same seven inputs, checkpoints, resource conditions and cap. Both runs reproduced the same opening and terminal checksums. The corrected run used 2,057,639 of 3,000,000 work units. Independent replays verified all 38 comparison outcomes and both extended trajectory checksums. The corrected report reproduced byte for byte.

Local evidence is in `runs/e02-rescued-response-followup-002/report.sexp`, with SHA-256 `f59e4a0d0b2250c63d42dcab602e87b508dba4f2e5a6e7dbb6fdf0cdbb0af614`. The first report remains in `runs/e02-rescued-response-followup-001/report.sexp`.

A subsequent replay verified that all five occupied ports still held their original edges and tested re-creation after paid removal. [Late anchor access](e02-late-anchor-access.md)
