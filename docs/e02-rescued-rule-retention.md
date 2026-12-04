# Retention after E02 selector-edge rescue

Follow the three executable rescues from the [selector edge-removal assay](e02-selector-edge-removal.md) and their paired shams. Fix the roster at seed 103 attempt 42, seed 104 attempt 187, and seed 106 attempt 102. Rebuild each opening checkpoint and reproduce both saved deletion and copy outcomes before following either branch.

After the copy attempt, run each private branch for exactly 327,680 native scheduler attempts, equivalent to 20 upkeep epochs. Add no further interventions. Monitor the generation-qualified recipient at revision changes, upkeep boundaries, and the exact deadline. Record when the branch first leaves the exact one-copy form and when it first leaves both the one-copy and two-copy forms. Preserve recovery, loss and other executable or inert forms separately.

Count all proposals routed to the original carrier and the subset executing either of the two exact copied forms. Count how many of those start with at least one free matter unit and four active tokens. Verify each native commit of either copied form by its single port-zero edge in the lineage record. Report commits for the entire follow-up and for the final five upkeep epochs. Keep the paired sham outcome even if the recipient stays inert. The sham controls the initial payment, while the two branches can diverge in topology, copy cost and later scheduler history.

Use a 2,000,000-work cap for restoring and reproducing the six copy branches. Follow-up production work is metered separately under the fixed attempt horizon. Preserve incomplete and unstarted branches. Reproduce the four unmodified trajectories from the earlier run. This measures retention and native edge expression after assisted rule creation. It does not compare the rescued partners against an authored rule.

```sh
sbcl --noinform --script scripts/e02-selector-edge-removal.lisp retention recurrence.sexp selector-removal.sexp
```

## Results

All six private branches reached the exact deadline. One of the three rescued recipients retained the exact one-copy encoding. The other two became inert after subsequent copy events, before the first upkeep boundary. All three shams remained inert throughout.

| Seed | First loss, native attempt | Form at deadline | Proposals with exact copied form | Funded proposals | Copied-rule edge commits | Edge commits in final five epochs |
| ---: | ---: | --- | ---: | ---: | ---: | ---: |
| 103 | 328 | Inert | 9 | 9 | 1 | 0 |
| 104 | 294 | Inert | 6 | 6 | 0 | 0 |
| 106 | — | One copy | 9,009 | 25 | 6 | 0 |

Seed 106's last copied-rule edge committed at attempt 139,402. A supplemental count found zero proposals with both required resources in the final five epochs, even though the encoding was still present. This establishes executable retention in one assisted branch and native edge expression before the deadline. Edge expression at the deadline remains unobserved.

Branch setup used 1,147,339 of 2,000,000 work units. Independent replays verified all six opening and terminal checksums, the proposal and funding censuses, and all seven copied-rule edge commits. The four unmodified trajectories also reproduced their previous checksums. The follow-up report reproduced byte for byte. The supplemental late funding counter is the only difference from the initial report.

Local evidence is in `runs/e02-rescued-rule-retention-002/report.sexp`, with SHA-256 `17bbd5357162063d8fe4be9bb26e56c790f67f6aea5a634e2c78a93bdef29129`.

All 40 funded proposals were subsequently compared against the original `S2-BOND` rule on the same inputs. [Partner choice results](e02-rescued-partner-support.md)
