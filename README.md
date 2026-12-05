# Recursive Hypergraph Chemistry

A research simulator for finite, locally interacting hypergraphs with recursive containment and editable physical rules. The research question is whether paid local edits can yield behaviors that persist and support later innovations.

The engine runs physical ribbons against a flat hypergraph. It includes fast resource epochs, upkeep and dissolution, exact checkpoint replay, and paid ribbon edits under strict and forgiving decoders. The [revised research plan](docs/research-plan.md) defines the staged experiments. The [current engine semantics](docs/semantics.md) describe the transaction API and the scope of the fixture results.

## Run the engine

Use 64-bit SBCL with bundled ASDF. From the repository root:

```sh
sbcl --noinform --script scripts/rhg.lisp test
sbcl --noinform --script scripts/rhg.lisp validate configs/E00.sexp
sbcl --noinform --script scripts/rhg.lisp run --config configs/E00.sexp
```

E00 reports 100 empty attempts and zero commits. The seed and absolute attempt limit come from the manifest. Invalid manifests and failed checks produce a nonzero exit status.

The tests cover fixed SplitMix64 and FNV-1a-64 vectors, bounded sampling, one million inlined draws with SBCL's allocation counter, and F00 clock advancement without random draws or commits.

The M1 fixtures exercise paid graph edits directly through the transaction API. They check ports and torus locality, rollback and generation reuse, exact resource costs, and conservation across 4,096 seeded transactions.

Run the fixed S1/S2 smoke world and resume its checkpoint to an absolute attempt limit:

```sh
sbcl --noinform --script scripts/rhg.lisp run --config configs/E01.sexp --checkpoint e01.sexp
sbcl --noinform --script scripts/rhg.lisp resume --checkpoint e01.sexp --until 12288
```

E01 reports attempt outcomes and physical inventory in the order atoms, edges, shells, and bindings. The smoke profile runs for two fast epochs. The longer [fixed-rule viability check](docs/fixed-viability.md) exercises upkeep across four seeds and three controls.

The M3 fixtures exercise self-modification, splicing, decoder behavior, and the provenance of committed edits. The E02 engineering profile supplies all nine B1 seeds. In the E02 profile, six are executable and the three hierarchy/interface seeds remain inert. The [ribbon viability report](docs/ribbon-viability.md) has the F23 and T1 results and describes the remaining work for the causal E02 comparison.

The E02 binder case establishes a change in partner choice under bounded matching and distinguishes persistence of an existing edge from the ability to re-create it. Exact unassisted recurrence was absent in four fresh seed pairs. The broader retained-novelty endpoint remains open. [Binder recurrence](docs/e02-binder-recurrence.md) · [Late partner reachability](docs/e02-late-partner-reachability.md)

```sh
sbcl --noinform --script scripts/rhg.lisp run --config configs/E02.sexp
sbcl --noinform --script scripts/ribbon-viability.lisp f23
sbcl --noinform --script scripts/ribbon-viability.lisp t1
```

The M4 containment slice adds paid wrapping and release, including redirection of nested parent bindings. The E04 engineering smoke enables the hierarchy instructions and validates the resulting graph and resources.

```sh
sbcl --noinform --script scripts/rhg.lisp run --config configs/E04.sexp
```

E05 enables paid bindings, one-hop signals, resource transfers, and local scheduling inside active child scopes.

```sh
sbcl --noinform --script scripts/rhg.lisp run --config configs/E05.sexp
```

The [M4.5 viability report](docs/physics-viability.md) records the full B1 seed sweep, fossil controls, and decoder assay. The registered gates passed at 21 upkeep epochs. The reference uses the existing v0.2 costs, 64 U per source per fast epoch, and strict decoding.

M5 adds paid calls between physical ribbons in the same scope. The E03 smoke manifest supplies authored callers and callees. Set `:cache nil` to decode on demand or `:composition :expanded` to run the literal expansion. The [E03 engineering report](docs/call-viability.md) records the fixture and cache replay results.

The matched E03 assay compares calls and literal expansion on the same native proposals, including the two-token call overhead and the difference in matcher states. [Matched proposal results](docs/e03-native-expansion.md)

```sh
sbcl --noinform --script scripts/rhg.lisp run --config configs/E03.sexp
sbcl --noinform --script scripts/call-viability.lisp
```

To advance a checkpoint in place, use `--save` with the same path. The previous valid checkpoint is kept beside it as `e01.sexp.previous`. The [M6 checkpoint report](docs/checkpoint-regression.md) records replay across E00–E05 and compatibility with versions 1–7.

```sh
sbcl --noinform --script scripts/rhg.lisp resume --checkpoint e01.sexp --until 16384 --save e01.sexp
```

Stage 1 telemetry emits one S-expression per sample. Run from a manifest or inspect an existing checkpoint. A longer run samples every 25 fast epochs and at the terminal attempt. The [telemetry report](docs/telemetry-regression.md) includes the replay results and the limits of the diagnostics.

```sh
sbcl --noinform --script scripts/rhg.lisp observe --config configs/E05.sexp --until 106496
sbcl --noinform --script scripts/rhg.lisp observe --checkpoint e01.sexp
```

Add `--run` to record the effective manifest, telemetry, and terminal checkpoint. The `report` command builds a Markdown summary and CSV tables from saved runs or existing sample streams. [Reporting commands and schemas](docs/reporting.md)

```sh
sbcl --noinform --script scripts/rhg.lisp observe --config configs/E05.sexp --run runs/E05/example
sbcl --noinform --script scripts/rhg.lisp report --run runs/E05/example
```

The M7 relay calibration runs isolated and in-situ probes against a saved fixture checkpoint in a separate process. It compares an intact relay, a direction-specific partition, and an unused-port sham. [Probe commands and holdout protocol](docs/relay-probe-protocol.md) · [Calibration results](docs/relay-probe-results.md)

Score a saved relay panel for a repeatable response class across disjoint seed blocks. [Response scoring command and coverage](docs/relay-response.md)

Compare registered response classes against an authored baseline and score retests 20 upkeep epochs after detection. [Behavioral retention manifest and outcomes](docs/behavior-retention.md)

The extended relay fixture adds a binding shuffle, a relevant-rule ablation, and a randomly selected size-matched ablation. [Extended control protocol](docs/relay-controls-protocol.md) · [Holdout results](docs/relay-controls-results.md)

The structural relay panel releases the outer shell with its measured ports preserved, cuts the bridge in a separate arm, and probes the two child branches in independent arenas. [Structural control protocol](docs/relay-structure-protocol.md) · [Holdout results](docs/relay-structure-results.md)

The work calibration measures production and probe execution with the same logical tariff. It reserves the complete structural panel against a quarter of measured production work, then records work and observations separately. [Work meter and calibration protocol](docs/probe-work-protocol.md) · [Calibration results](docs/probe-work-results.md)

The native relay calibration measures paid patch energy flow, neighboring graph persistence, and the diversity of committed local reactions. [Native readout protocol](docs/relay-native-protocol.md) · [Holdout results](docs/relay-native-results.md)

Replay a checkpoint with transaction lineage enabled to see how writes to vertex rows and ribbon versions feed later commits. [Lineage schema and coverage](docs/lineage.md)

```sh
sbcl --noinform --script scripts/rhg.lisp trace --checkpoint e01.sexp --until 32768
```

The innovation report follows canonical rule signatures through checkpoint replay. It records first appearance, committed use, and persistence across upkeep epochs. [Retention definitions and report schema](docs/innovation.md)

```sh
sbcl --noinform --script scripts/rhg.lisp innovation --checkpoint e01.sexp --until 32768
```
