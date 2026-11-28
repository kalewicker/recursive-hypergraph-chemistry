# M6 checkpoint regression protocol

The fixed roster pairs each E00–E05 reference manifest with seeds 101–104. The harness overrides each attempt horizon to 65,536 and retains the manifest's initial inventory and physics. E00 is the empty-world control. Checkpoints are written at attempts 16,384 and 32,768. The previous file must reproduce the bytes of the first write and load at its original attempt. Restore the latest file at 32,768 and compare its logical state with the uninterrupted world.

Compare both worlds through attempt 65,536, checking outcome, anchor and carrier slot and generation, scope path, and recycled energy for each of the 32,768 paired steps per cell. Validate ledgers and incidence at the two intermediate saves, and on both worlds at attempts 49,152 and 65,536. Require byte-identical terminal checkpoint files. An assigned cell is complete only after all checks pass. Retain partial output on failure.

Run the harness from the repository root with a fresh output directory. It writes checkpoints inside the directory and one CSV row per completed cell to standard output.

```sh
sbcl --noinform --script scripts/checkpoint-regression.lisp runs/m6-checkpoints-001/replay
```

This regression tests deterministic persistence and replay. The manifests supply the existing engineering worlds.
