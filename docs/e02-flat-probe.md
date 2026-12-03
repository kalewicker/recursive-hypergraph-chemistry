# Flat E02 rule probe

The assay tests one selected root ribbon in its native graph. For each probe seed, it draws one primitive anchor from the actor's patch and forces the actor and anchor through the existing ribbon transaction. The contact list is the normal scheduler list for that patch. Both arms use the same generation-qualified anchor and matcher seed. They run on separate clones. The sham rewrites the executable head with its original byte. The disabled arm writes an inert header with the same slot, port bindings, and resources.

The readout counts committed root vertex and edge changes and records syntax edit counts separately. The panel reports the anchor's starting bit and role, the transaction outcome, and the source checkpoint checksum and actor revision. It measures a single forced reaction in the source graph. Scheduled behavior, equivalence across different graphs, and 20-epoch behavioral retention need separate observations.

## Fixed engineering check

Use an authored bit-setting positive control and the first signature outside the opening census in editable E02 seed 101, observed at upkeep boundaries 1–4. Use stable scope order to select one if several appear together. Run probe seeds 701 and 702 with both arms for each source. The authored control should commit one bit change in each sham and yield an inert decoder result with zero changes in each disabled trial. Native responses have no required effect.

Each panel is tested against the measured seed-101 shared cap of 348,653 work units. Reserve 24,000 for setup and 78,000 per cell, or 336,000 total. Settle each panel against its measured work. Exhausted cells remain in the roster with their recorded status. The authored fixture is a separate calibration and does not consume native E02 probe work. The production replay that recovers the native source is outside probe accounting.

```sh
sbcl --noinform --script scripts/e02-flat-probe.lisp
```

## Results

All four authored trials completed for 30,513 work. Both shams committed one bit change, and both disabled trials returned `:invalid-carrier` with zero root changes.

The first native nomination appeared at epoch 1, attempt 16,384, at slot 265 generation 1. The panel exhausted setup after charging 23,974 work. All four trials remained unstarted, so the native response is indeterminate.

A separate profile replayed to the same checkpoint and measured overhead without running probe transactions. Checkpoint capture used 54,097 work. Per trial, copying the image used 34,748, restoration including its integrity check used 100,374, schedule construction used 4,600, and final validation used 85,601. Those operations alone total 955,389 work for a four-trial panel, compared with the paired cap of 348,653. The work tariff charges table traversal and ledger checks across the whole world, which dominate this implementation's cost.

```sh
sbcl --noinform --script scripts/e02-flat-probe.lisp profile
```

Local evidence is in `runs/e02-flat-probe-001/`. The panel and profile SHA-256 values are `e2fce90a14b0f87a162c4b197d2c6ce6f98c7e9a0a40f09c03e3d974a6d867cf` and `a6b8037752e668fe35b44a5963231822f789c64b8f55d92bc1241a3b257ba9ae`.

## Staged preview calibration

Restore and validate one private world during setup. Each trial uses the same matcher, VM, and paid transaction overlay as a committed reaction. A successful preview reads the staged effects, returns `:would-commit`, and aborts the overlay. Cleanup restores the trial's head token, attempt fee, and PRNG state. The preview decodes without caching and the panel still requires strict, flat worlds with interfaces and calls disabled.

Use the original authored and native source selection with fresh probe seeds 703 and 704. Keep the prior panel as a separate record. Reserve 170,000 work for setup and 30,000 for each of four cells, 290,000 total against the same 348,653-work cap. Check the authored one-bit effect and the disabled trial outcomes. The native response remains open to measurement. The preview tests compare staged outputs with committing clones and check the pretrial state after metered interruptions.

```sh
sbcl --noinform --script scripts/e02-flat-probe.lisp preview
```

The authored preview completed four trials for 5,307 work and recovered one staged bit change in each sham. Both disabled trials returned `:invalid-carrier`. The native preview completed four trials for 159,467 work. The nominated patch had zero active tokens at the checkpoint, so all four trials returned `:no-energy` at the attempt fee. There is no behavioral response measurement for that candidate under funded conditions. A committing clone agreed with every native trial.

Both preview and original reports reproduced byte for byte. The preview record is `runs/e02-flat-preview-002/report.sexp` with SHA-256 `ab118b36749a36e0806206857efad0b49b54a8c1f9bae852ff85122f58b5c54c`. The first preview run is preserved separately. It stopped in the authored control because the staged effect reader attempted to access an absent lineage recorder. After extracting a shared effect reader, the full preview ran with the original seeds and caps.
