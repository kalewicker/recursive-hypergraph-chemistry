# E03 fixture with shared physical callees

Build three authored fixtures in a one-patch world with the same free matter and energy at construction start. Install two distinct caller programs, A and B. Both use the existing `SETBIT 1` and `FLIP` plus `SETROLE` helpers. B then performs one extra `FLIP`. Keep the original primitive-anchor guard.

| Arm | Caller links | Helper inventory |
| --- | --- | --- |
| Shared | Two three-endpoint links connecting both callers to the two helpers | One copy of each helper |
| Dedicated | One binary link from each caller to each of its own helpers | Two copies of each helper |
| Expanded | Literal action sequences with no call instructions | No helper carriers |

The shared caller programs add a binder for the other caller and test the two three-endpoint links. Count that extra syntax when measuring the physical footprint. Record matter committed at construction, physical inventory, construction energy and energy spent per subsequent event. Every built fixture must pass the same resource and incidence checks.

Run eight scripted native rule attempts in each fixture, covering both callers, both opening anchor bits, and forward and reverse contact order. Use a fresh primitive anchor for each attempt. Verify that all three arms agree on the resulting anchor bit and role, that caller A finishes at bit zero and caller B at bit one, and that both shared callers enter the same two generation-qualified helper revisions. Record matcher state and work for each event. The scripted inputs select the actor and anchor without sampling the world scheduler.

On copies of the shared opening, separately rebuild the second helper unchanged and replace its actions with a same-length successful return while preserving its guard. Probe both callers on their first bit-zero input. This tests whether one physical helper contributes to both responses. Preserve all cells and report any failure. This is an authored reuse and cost fixture with a fixed roster. Emergence and retention of sharing remain separate experiments.

```sh
sbcl --noinform --script scripts/e03-shared-callees.lisp
```

## Results

All 24 assigned attempts committed the expected anchor bit and role. In the shared arm, both caller programs entered the same helper revisions `(10 1 0)` and `(11 1 0)` on all eight attempts. The dedicated arm used separate helper identities for the two callers. The shared-tail sham reproduced both target outcomes. Suppressing the shared tail changed caller A's output from `(0 1)` to `(1 0)` and caller B's from `(1 1)` to `(0 0)`.

| Arm | Caller tokens, A and B | Construction matter | Construction energy | Per-event energy, A and B | Work across eight events |
| --- | --- | ---: | ---: | --- | ---: |
| Shared | 26, 28 | 146 | 33 | 6, 7 | 1,220 |
| Dedicated | 21, 23 | 152 | 37 | 6, 7 | 500 |
| Expanded | 9, 11 | 52 | 24 | 4, 5 | 120 |

The shared fixture saved six matter units and four construction energy tokens compared with dedicated helper copies. The extra binder and link tests raised match work. Literal expansion used the least matter, energy and work for these two short authored programs. The expansion's simpler topology and entry pattern were equivalent on the registered primitive inputs.

A separate inventory count and untraced replay verified all three physical layouts, all 28 main and control attempts, and the three main terminal checksums. The report reproduced byte for byte.

Local evidence is in `runs/e03-shared-callees-001/report.sexp`, with SHA-256 `e7ae71dab4ef4b54532da47199c6eecb7fb4b1ffb010c3339408d20b944a0e4a`.
