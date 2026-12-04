# E02 retention feasibility

## Fixed engineering check

Run seeds 101 and 102 with the E02 B1 initializer, strict decoder, heterogeneous sources, and upkeep. Each seed has editable and syntax-frozen arms. Before stepping, require the opening checkpoints to agree after normalizing the edit-permission flag. Observe every upkeep boundary through epoch 24, or 393,216 attempts per arm. Nominate the first observed instance of each signature outside the opening census during epochs 1–4. For every nomination, track its generation-qualified location and signature through its due epoch, 20 upkeep epochs after detection. A sampled absence is terminal for this diagnostic.

Record production work and validate conservation at each boundary. Use the lower of the two quarter-work caps for both arms of a pair. Count compatible relay candidates and completed assays. E02 disables hierarchy and interfaces, and the current relay assay requires a shell with signal bindings and a cut path. This check therefore records the compatibility gate before spending probe work. Signature census and checkpoint checksums are collected outside the production meter.

The frozen arm must show zero endogenous ribbon-effect events and every executable instance at a sampled boundary must belong to the opening census. The E02 scheduler runs at the root. Role edits address primitives, scope bindings require an enclosing carrier, and the ribbon edit and splice operations check edit permission. Upkeep damage remains part of both arms. The census covers upkeep boundaries and the endogenous event count covers the full trajectory.

```sh
sbcl --noinform --script scripts/e02-retention-feasibility.lisp
```

## Results

All four arms completed all 24 upkeep boundaries. The frozen arms passed the continuous endogenous edit counter and the boundary census checks. An independent read of the report verified the roster, boundary clocks, shared caps, candidate outcomes, and zero assay counts. A full replay reproduced the report byte for byte.

| Seed | Arm | Production work | Shared probe cap | Early signature nominations | Present through due epoch | Endogenous ribbon events |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 101 | Editable | 1,394,613 | 348,653 | 4 | 4 | 100 |
| 101 | Frozen | 1,985,956 | 348,653 | 0 | 0 | 0 |
| 102 | Editable | 1,388,681 | 347,170 | 2 | 1 | 238 |
| 102 | Frozen | 1,975,021 | 347,170 | 0 | 0 | 0 |

Five of six nominated instances had the same executable signature at their original generation-qualified locations through their due boundary. One instance was absent at a sampled boundary. The current relay assay admitted zero E02 candidates in either arm. The behavioral retention endpoint is therefore unmeasured. The measured caps also fall below the 1,830,000-work reservation of the existing structural relay calibration. A compatible E02 assay needs its own work measurement. [Reference probe reservation](probe-work-results.md)

Local evidence is in `runs/e02-retention-feasibility-002/result.sexp`, with SHA-256 `52e1d12401a4057dc9f2f2690f317adf9f04b859034829a72e928ea1fb3f4945`. The first output directory preserves a compile failure before any arm advanced. The corrected run used the entire original roster and horizon.

A later flat-rule probe recovered an authored bit change. Whole-world cloning exceeded the native E02 work allowance. [Flat probe and work profile](e02-flat-probe.md)

The six nominations were subsequently compared against their initialization encodings on sampled fee-funded native proposals. [Cohort exposure protocol and results](e02-cohort-exposure.md)
