# E02 original partner reachability after late edge removal

Use all five occupied-anchor cases from the [late anchor-access assay](e02-late-anchor-access.md). Rebuild the same paid removal and sham forks and verify their saved outcomes. Compare the rescued one-copy rule and `S2-BOND` on each cleared anchor, with the same actor, balances, contact roster, and original generation-qualified partner as the target. Keep the two reference rows from the earlier assay.

For each rule, compare the native match list, the list with the eight-match limit removed but the 256-check budget retained, and the complete match list. Use the same finite search bound as the [earlier match-cap assay](e02-edge-match-cap.md). Both rules must decode to one binary port-zero edge addition. Stage that edge action once per distinct partner in the complete list to verify legality. Report the original partner's reachability and assignment share in each list.

Also run one prescribed contact-order intervention. Move the original partner to the front when present and preserve the order of every other contact. Use the native eight-match and 256-check limits. This checks whether putting that one contact first can recover the original edge within the existing limits. Record the target's current role, state, port occupancy and contact membership. Keep unsuccessful, unavailable and unstarted comparisons in the five-case denominator. The replay and comparison cap is 4,000,000 work units. The native trajectory and the five original edge lifetimes remain observation-only.

```sh
sbcl --noinform --script scripts/e02-selector-edge-removal.lisp anchor-reachability selector-removal.sexp partner-support.sexp response-followup.sexp anchor-access.sexp
```

## Results

Both rules could legally re-create all five original edges in the complete search. The original partners were present in the contact list, had state and role zero, and had free ports after removal. `S2-BOND` reached 73 legal partners in each complete search. The one-copy rule reached 22. Within each rule the full assignment count was the same for every eligible partner, giving the original edge a share of 1/73 and 1/22, respectively.

| Rule and source contexts | Native limits | 256 checks, any match count | Complete search | Original partner first, native limits |
| --- | ---: | ---: | ---: | ---: |
| `S2-BOND`, three earlier misses | 0/8 | 1/73 | 1/73 | 1/8 |
| `S2-BOND`, two earlier hits | 1/8 | 1/73 | 1/73 | 1/8 |
| Rescued, three earlier misses | 0/8 | 0/226 | 1/22 | 8/8 |
| Rescued, source attempt 73,788 | 8/8 | 78/224 | 1/22 | 8/8 |
| Rescued, source attempt 139,402 | 8/8 | 79/227 | 1/22 | 8/8 |

Removing the eight-match limit was enough to recover all three missed edges for `S2-BOND`. The rescued rule still missed them at 256 checks in native order. Placing the original partner first recovered the exact edge on every rescued match at all five checkpoints. Thus the copied binder changed the set of legal partners, and the native search order and budget determined whether the already-legal original partner appeared in the chosen list.

The assay used 3,206,101 of 4,000,000 work units. Independent replay confirmed all ten complete counts, five legal exact edge additions and 80 reordered trial outcomes. The earlier deletion outcomes, continuity records and terminal checksums were reproduced. The new report reproduced byte for byte.

Local evidence is in `runs/e02-late-partner-reachability-001/report.sexp`, with SHA-256 `01b5404893cc2c7ec1fa8bcf49a142c27270e564263634df9d28b78f43216cd5`.
