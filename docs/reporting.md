# Stage 1 run reporting

Record a fresh manifest run, then render reports from its saved telemetry.

```sh
sbcl --noinform --script scripts/rhg.lisp observe --config configs/E05.sexp --until 106496 --run runs/E05/example
sbcl --noinform --script scripts/rhg.lisp report --run runs/E05/example
```

Recording creates a new directory and publishes an effective `manifest.sexp` with the chosen horizon and resolved defaults. It writes one Stage 1 S-expression per line to `samples.sexp`. A completed run also has `checkpoints/latest.sexp` and a terminal `status.sexp`. A handled failure records failed status and keeps completed samples. A run with a manifest and no terminal status is incomplete. The reader validates sample order, interval accounting, and the planned horizon of complete runs. For interrupted inputs it retains complete lines and records whether it discarded an unterminated tail.

One recorded run defaults to a new `report/` subdirectory. For multiple runs or standalone sample streams, provide a fresh destination with `--output`. Repeated inputs are rejected. The report uses the order supplied, reads the saved records, and leaves the source files intact.

```sh
sbcl --noinform --script scripts/rhg.lisp report --run runs/E05/example --run runs/E04/example --output runs/comparison
sbcl --noinform --script scripts/rhg.lisp report --samples samples.sexp --output runs/legacy-export
```

## Report schema 1

| File | Row grain and contents |
| --- | --- |
| `summary.md` | One report with the input roster, terminal statuses, attempts, and counts |
| `runs.csv` | One row per input with its origin, profile, seed, effective manifest, status, and sample coverage |
| `metrics.csv` | One row per sample with physical stock, connectivity, motifs, rule diversity, and available functional evidence |
| `outcomes.csv` | One row per outcome present in a sample, with cumulative and interval counts |
| `hierarchy.csv` | One row per sample and depth or branching measure |
| `resources.csv` | One row per sample and world, patch, or scope pool |
| `rule-signatures.csv` | One row per sample and canonical rule signature, including the bytes for collision checks |
| `performance.csv` | One row per sample with active anchors, interval work measured in attempts, recycling, and boundary traffic |

The CSVs use UTF-8, CRLF line endings, and RFC-style quoting. Counts are integers and fractional measurements use nine decimal places. The raw samples retain exact ratios. Missing measurements use `NA`. A standalone schema-1 stream is reported as unverified with unknown experiment, seed, and planned horizon. Probe results, behavioral retention, and timing or allocation measurements require separate instrumentation.

## Reporting regression

The fixed engineering check records one world for each E00–E05 manifest at seed 101 and 106,496 attempts, then exports the six recorded inputs twice. It also exports the six prior schema-1 sample streams in the same order. Require exact equality of repeated exports and of the six measurement tables across the two input formats. Compare the recorded samples and terminal checkpoints to the prior telemetry regression. Verify CSV framing, missing values, outcome and resource totals, hierarchy rows, and signature hashes with a separate reader. [Prior telemetry regression](telemetry-regression.md)

All six runs completed and their 18 samples and terminal checkpoints matched the prior regression byte for byte. Repeated exports matched across all eight files. The six measurement tables also matched the standalone-stream exports. A separate CSV reader reconciled 54 outcome rows, 1,490 resource rows, and 81 signature hashes. All 67 tests passed, including a forced checkpoint failure that left both flushed samples readable and recorded failed status.

The first reporting regression and audit are in `runs/m6-reporting-001/`. A subsequent check confirmed that preserving flushed samples on errors left completed-run data and report measurements identical. That check is in `runs/m6-reporting-002/` and used registered tree `82d578bc332c35045709a4e1b1d648871346a2ed`, preserved in source commit `09df5ada7f04e37c8355bfb8317c56784ba89af6`.
