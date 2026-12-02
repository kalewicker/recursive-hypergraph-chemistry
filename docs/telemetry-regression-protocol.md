# Stage 1 telemetry replay protocol

The fixed panel uses the checked-in E00–E05 worlds at seed 101. Override the attempt horizon to 106,496 in each cell. This covers the first scheduled Stage 1 sample at 102,400 attempts and a terminal interval of 4,096 attempts. Run each observed world alongside the same profile with observation disabled.

At all three sample clocks per cell, require equal canonical logical state including the PRNG, outcomes, and event history window. Verify ledger conservation, port incidence, physical inventory, and active-anchor bounds. Compare each interval's recycled energy against the sum of unobserved step readouts. Write a row only when the cell completes. Keep the fixed roster and preserve partial evidence on failure.

```sh
sbcl --noinform --script scripts/telemetry-regression.lisp runs/m6-telemetry-001/samples
```

This panel tests observer isolation and telemetry accounting in existing engineering worlds. The F15–F17 fixtures separately test the nesting, homogeneous connectivity, and endpoint motif diagnostics. Behavioral retention requires probe evidence.
