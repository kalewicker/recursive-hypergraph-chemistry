# E02 edge response after clearing late anchor ports

Use the five occupied-anchor checkpoints from the [rescued response follow-up](e02-rescued-response-followup.md), all on seed 106. They follow source attempts 448, 49,153, 57,401, 73,788 and 139,402. Keep the open-anchor and inert-recipient rows in the report without further intervention. Verify the earlier opening and terminal checksums for all seven rows.

At each occupied anchor, restore two private worlds. In the treatment, pay to delete the incident edge at anchor port zero. In the sham, pay to delete the lowest-slot edge with the same owner and a payer-local endpoint that touches none of the original anchor, actor, original target partner or endpoints of the treatment edge. Record failed or unavailable shams. Before either deletion, recycle the payer's own spent tokens to a six-token floor if needed. This covers the paid deletion and leaves at least four active tokens for the edge-add probe. After either deletion, use the existing matter transfer procedure if the payer still lacks one free unit. Verify equal post-deletion and post-supply resource pools and the original ordered contacts in both forks.

Record the late edge's endpoints and whether they already form the registered edge. The supplemental continuity check follows each edge by slot and generation from its source commit through the opening of its follow-up attempt. Then enumerate the usual matcher choices for the live rule and `S2-BOND` on the original actor and anchor. Compare the probability of any edge, the dominant partner share, and reachability of the exact original partner. When the anchor is cleared, also record whether the original partner's port zero remains occupied. This tests whether access to the anchor suffices under supplied resources, while allowing the other endpoint of the removed edge to change occupancy as required by the deletion.

Use a 4,000,000-work cap for restoration, deletion, supply, validation and paired probes. Keep every assigned checkpoint and both arms with their terminal statuses. The continued trajectory runs without either deletion.

```sh
sbcl --noinform --script scripts/e02-selector-edge-removal.lisp anchor-access selector-removal.sexp partner-support.sexp response-followup.sexp
```

## Results

All five occupied ports still held their original edges. The slot and generation stayed the same from each source commit through its 20-epoch follow-up opening. The earlier vacancy failures in these five contexts therefore occurred while the original structures were still present.

After a paid anchor-edge deletion, both rules could stage an edge on all eight matches at all five checkpoints. The rescued rule concentrated all eight matches on one partner in every case, while `S2-BOND` reached eight distinct partners. All five matched sham deletions left both rules at `:no-match`. The post-deletion and post-supply pools matched within every pair.

| Source attempt | Original partner | Rescued partner after anchor deletion | Exact edge reachable by `S2-BOND` after deletion |
| ---: | --- | --- | --- |
| 448 | `(145 1)` | `(101 1)` | 0/8 |
| 49,153 | `(147 1)` | `(101 1)` | 0/8 |
| 57,401 | `(152 1)` | `(101 1)` | 0/8 |
| 73,788 | `(99 1)` | `(99 1)` | 1/8 |
| 139,402 | `(100 1)` | `(100 1)` | 1/8 |

The rescued rule re-created the original edge on all eight matches in two contexts, and chose a different partner in three. Every original partner had a free port zero after the anchor-edge deletion. The three misses leave open whether the original edge could be re-created under a different match budget or contact order.

The probes used 3,161,304 of 4,000,000 work units. Independent replay verified all 90 committing trial outcomes, both unmodified trajectory checksums and the five uninterrupted edge lifetimes. The final report reproduced byte for byte. The supplemental continuity fields are the only additions to the initial report.

Local evidence is in `runs/e02-late-anchor-access-002/report.sexp`, with SHA-256 `e2a0baf239160a1eccafbff6b7f328601f4183a53af2652ae8a382aa1de134bf`.

A complete-search follow-up confirmed that both rules could re-create all five original edges and tested their sensitivity to contact order. [Partner reachability](e02-late-partner-reachability.md)
