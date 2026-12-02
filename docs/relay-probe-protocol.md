# M7 relay probe calibration

The authored fixture has a two-level candidate with four physical ribbons. An input pulse at outer P0 reaches the inner shell's exterior mailbox. A ribbon forwards it inward. The inner primitive relays it out through inner P1. A second outer ribbon forwards it along the edge to the sibling primitive, whose ribbon emits at outer P1. The native world includes an unrelated flipping rule in a different patch.

Compare intact, partitioned, and sham replicas. The partition changes inner P1 from bidirectional to inward-only. The sham applies the same change to unused inner P2. Both keep the target port, inward permission, incidence, and opening resources. Apply these edits only to probe copies. The input pulse uses one ordinary paid send at attempt zero. The no-stimulus condition leaves the input empty and incurs no send cost. Read the first bit one at outer P1 after a scheduled attempt. Keep running each cell to its assigned terminal attempt.

The isolated arena contains only the candidate and its nested scopes. It preserves descendant IDs and generations, binding permissions, internal pools, and pending mailboxes. The candidate's exterior ports act as the stimulus and readout points. The arena has 256 active tokens in its root patch and no source. The in-situ mode retains the entire native checkpoint, including the unrelated scheduler activity. Both modes derive the same initial probe PRNG state per seed. Changes in committed reactions can cause subsequent random draws to diverge.

## Fixed holdout

Run seeds 105–108 in both modes, with all three arms and both stimulus conditions. Assign 256 scheduled attempts to each of the 48 cells and reserve exactly 12,288 attempts before starting. Require all cells complete. Require an output within 256 attempts for each of the 16 intact or sham pulse cells and zero outputs for the 32 partitioned pulse or no-stimulus cells. Preserve raw outcomes, including any missed responses. Report matched latencies, reaction commits, matcher checks, VM instructions, and committed membrane sends. The stimulus send is separate from scheduled-attempt traffic.

Development seeds 101–104 used 128 attempts. Two native intact pulses produced an output by that cutoff and two did not. Isolated intact pulses all produced an output. The 256-attempt horizon is fixed before the holdout runs, with no extension or retry after launch.

```sh
mkdir -p runs/m7-relay-001
sbcl --noinform --script scripts/f18-relay.lisp prepare runs/m7-relay-001/fixture.sexp
sbcl --noinform --script scripts/f18-relay.lisp run runs/m7-relay-001/fixture.sexp
```

This is one F18 calibration contrast on a supplied interface relay. Its admission limit counts scheduled attempts. The production work cap also needs accounting for extraction, interventions, and complete panels. Shuffle, ablation, flattening, child-union controls, retention, and native energy or graph readouts remain open.
