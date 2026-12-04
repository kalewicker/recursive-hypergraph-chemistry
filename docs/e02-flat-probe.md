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

## Funded detection and follow-up calibration

Use the same authored bit-setting rule with an empty active pool and 120 spent tokens. For the native panel, use the original E02 seed-101 candidate and follow its signature and generation-qualified location at each upkeep boundary through detection plus 20 epochs. If the nominated instance becomes absent at a sampled boundary, retain that outcome and leave its follow-up cells unstarted.

At each assayed checkpoint, recycle enough spent tokens in the private payer pool to reach 65 active tokens. This covers the attempt fee and leaves the larger energy guard threshold of 64 available to the matcher. Use that pool in both probe arms. If the spent pool cannot supply the shortfall, record the funding failure and leave all cells unstarted. The report records opening and intervention balances. Production worlds continue on the original trajectory.

Use probe seeds 705–706 at detection and 707–708 at follow-up. The two native panels share the prior 348,653-work cap. Each reserves 168,000 setup work and 1,500 work per cell, totaling 174,000 per panel. The authored fixture uses a separate calibration budget. Keep all assigned trials and record any setup or cell exhaustion. The authored shams should stage a bit change. The native responses are open to measurement.

```sh
sbcl --noinform --script scripts/e02-flat-probe.lisp funded
```

All four authored trials and all eight native trials completed. The native panels used 319,467 work in total and left 29,186 available. The same executable signature was present at every sampled boundary through epoch 21.

| Native checkpoint | Opening active | Opening spent | Recycled for test | Sham bit flips | Disabled bit flips | Work |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Epoch 1 | 0 | 352 | 65 | 2 of 2 | 0 of 2 | 159,608 |
| Epoch 21 | 29 | 348 | 36 | 1 of 2 | 0 of 2 | 159,859 |

The other follow-up sham returned `:no-match`. The funded result shows that the ribbon can still produce the effect in the later graph. These fresh anchor draws did not establish a repeatable follow-up response. All eight native previews matched runs that committed on separate clones.

The report reproduced byte for byte. Local evidence is in `runs/e02-flat-funded-001/report.sexp` with SHA-256 `d4988bec27d9e58c4a117263a9b0051e6fc93db50edef1f489952e3a32861562`.

## Fixed anchor follow-up

Select the same native candidate as above. Before evaluating any reaction, draw two distinct primitive anchors from its patch at detection using seeds 709 and 710 in that order. Use the assigned IDs and generations in both arms at both epochs. Hold the per-anchor matcher seed fixed across time. If an anchor is unavailable, record that outcome and keep its assignment. The same 65-active-token floor, 174,000-work reservation per epoch, and shared 348,653 cap apply.

Record the anchor's state, role, and incident edges before each trial. This paired diagnostic holds anchor identity and matcher seed fixed through the follow-up. Anchor state, its neighborhood, and matching partners can evolve.

```sh
sbcl --noinform --script scripts/e02-flat-probe.lisp fixed-anchors
```

All eight trials completed for 319,760 work, leaving 28,893 of the shared cap. Both assigned anchors retained their generations and port-0 edges. All four disabled controls returned `:invalid-carrier` with zero bit changes.

| Anchor | Detection sham | Follow-up sham | State of the port-0 partner |
| --- | --- | --- | --- |
| Slot 38, generation 1 | No match | One staged bit flip | Changed from 0 to 1 |
| Slot 42, generation 1 | No match | No match | Stayed at 0 |

The decoded rule requires the port-0 partner to be a role-zero primitive in state 1. The state change at slot 38's partner satisfies a guard that failed at detection. The same anchor also changed state, and this panel did not intervene on either endpoint. The result documents a context-dependent response on an unchanged anchor roster.

Committing clones agreed with every trial, and the report reproduced byte for byte. Local evidence is in `runs/e02-flat-fixed-anchors-001/report.sexp` with SHA-256 `358fad256c910d38a932eae3e628428bca937f1af94f749ce219f903bc9c099a`.

## Endpoint bit intervention

Use the same E02 seed-101 ribbon at slot 265 generation 1 and the two primitives at slots 38 and 39, both generation 1. At epochs 1 and 21, cross anchor bits 0 and 1 with partner bits 0 and 1. Each combination has a sham on the ribbon and a disabled-ribbon control. Use matcher seed 711 for all trials. Both endpoint bits are written in each cell on the private probe world before staging the attempt. The response is one staged state change at slot 38.

Require the original primitive identities and a binary edge joining their port-0 endpoints. Record lost targets or unavailable partners without substitution. The registered expectation is a flip in shams with partner bit 1 and zero flips with partner bit 0. All disabled trials should produce zero flips. Count all 16 assigned trials. Each checkpoint panel reserves 166,000 setup work and 1,000 per cell, or 174,000 total, under the existing 348,653 cap. The active-token floor stays at 65.

```sh
sbcl --noinform --script scripts/e02-flat-probe.lisp endpoint-bits
```

All 16 trials completed for 320,921 work, leaving 27,732. The partner's assigned bit predicted the response at both checkpoints, across both starting anchor bits.

| Trial condition | Epoch 1 | Epoch 21 |
| --- | --- | --- |
| Sham, partner bit 0 | 0 of 2 anchor flips | 0 of 2 anchor flips |
| Sham, partner bit 1 | 2 of 2 anchor flips | 2 of 2 anchor flips |
| Disabled ribbon | 0 of 4 anchor flips | 0 of 4 anchor flips |

Every positive trial identified slot 38 generation 1 as the only vertex with a staged bit change. Under the funded assay, setting the partner's bit to 1 was sufficient for a flip in the detection graph, and clearing it blocked the flip in the follow-up graph. This establishes the bit requirement for this ribbon and the registered endpoint pair at these two checkpoints.

All trials agreed with committing clones. The full report and the older fixed-anchor and funded reports reproduced byte for byte. Local evidence is in `runs/e02-flat-endpoint-bits-001/report.sexp`, SHA-256 `4d88ed817296fbfebf6113f0db998f8111f75b564ff8994961c22bbb633b38b1`.

## Ancestral token restoration

Replay the first native candidate's endogenous edit at attempt 814. Capture the full version-16 encoding before the attempt and the version-17 encoding after. Require an exact one-token flag change at cursor 1 and record the target, actor, and attempt. Use the verified descendant at epoch 1 and again at epoch 21. An absent candidate or a changed encoding leaves the follow-up trials unstarted.

Use the same generation-qualified anchor and partner. Hold the anchor bit at 0 and assign partner bit 0 or 1. In each condition write the original derived byte in the sham and the immediate ancestral byte in the restoration arm. The edited location, chain length, bindings, funding, and matcher seed 712 are matched. The expected flip is on partner bit 1 for the sham and partner bit 0 for the restoration. Count all eight assigned trials and reserve 166,000 setup work plus 1,000 per trial for each checkpoint under the existing 348,653 cap.

```sh
sbcl --noinform --script scripts/e02-flat-probe.lisp ancestral
```

All eight trials completed for 320,101 work, leaving 28,552 of the paired cap. The verified edit changed byte 2 to 66 at cursor 1. At both checkpoints, the sham flipped the anchor only with partner bit 1. Restoring byte 2 flipped the anchor only with partner bit 0. Committing clones agreed with every trial.

The single edit controls which partner bit admits a flip on these funded inputs. The opening authored ribbon already encodes the positive partner-bit guard. An assay against the authored encoding would be needed to establish behavioral novelty.

The report and earlier funded, fixed-anchor, and endpoint-bit reports reproduced byte for byte. Local evidence is in `runs/e02-flat-ancestral-001/report.sexp`, SHA-256 `84b4c1992817774702f1d2f6b2ec68117cb89f96ab6d3efe1003bd64695264b9`.

## Authored encoding comparison

Use the verified version-0 and version-17 byte sequences and the same generation-qualified ribbon and endpoint pair at epochs 1 and 21. Hold the anchor bit at 0 and test partner bits 0 and 1 with matcher seed 713. Rebuild the chain in both arms, using the current version-17 encoding for the sham and the version-0 encoding for the authored arm. Retain the exterior actor identity, root graph, and binding directions. The authored chain releases two syntax atoms and two links. Credit those four matter units to inactive stock inside the carrier, keeping total matter and the root payer balances matched. Both arms use the same 65-active-token floor.

Assign all eight trials in advance under the existing 348,653-work cap. Reserve 166,000 setup work and 1,000 per trial at each checkpoint. The readout is the staged change to the registered anchor. Both encodings are expected to flip it with partner bit 1, subject to the descendant's additional matching requirements. This comparison scopes novelty to the tested inputs and graph contexts.

```sh
sbcl --noinform --script scripts/e02-flat-probe.lisp authored
```

All eight trials completed for 325,851 work, leaving 22,802 of the paired cap. At both checkpoints, the authored and descendant encodings staged the same anchor flip with partner bit 1 and returned `:no-match` with partner bit 0. A separate committing-clone check verified every readout and validated the resource ledger after each chain replacement.

The edit at attempt 814 changed the response relative to the immediate predecessor. On this panel, version 17 reproduced the original authored response. The staged readouts provide no evidence of behavioral novelty on these inputs.

The authored report and the earlier funded, fixed-anchor, endpoint-bit, and immediate-ancestor reports reproduced byte for byte. Local evidence is in `runs/e02-flat-authored-001/report.sexp`, SHA-256 `ca8dd2280283f215a1629f01e1ddd4553d5742b02e829cf4c0bbc670220688c1`.

## Restricted matcher contacts

The descendant adds two distinct primitive binders to the authored rule, including a role-zero primitive in state 1. Test the same endpoint pair at epochs 1 and 21 with anchor bit 0 and partner bit 1. Use matcher seed 714 and the same authored and rebuilt descendant arms. At detection, register the first two role-zero primitives by slot in the actor's patch outside the endpoint pair. Keep their generations fixed for follow-up and record an unavailable target without substitution.

Give the matcher four contact lists in normal scheduler order. The endpoints-only list includes the anchor and its port-0 partner. The one-extra list adds one state-1 primitive. The two-zero list adds both extra primitives in state 0. The two-with-one list includes both with bits 1 and 0. All other vertices and incidences stay live on the private copy. The registered prediction is that the authored encoding flips the anchor in every condition, while the descendant flips it only with two extras including a state-1 primitive.

Keep all 16 trials. Reserve 166,000 setup work and 1,000 per trial at each checkpoint under the existing 348,653-work cap. Keep the 65-active-token floor. This intervention measures execution under prescribed contact lists.

```sh
sbcl --noinform --script scripts/e02-flat-probe.lisp contact-context
```

All 16 trials completed for 326,165 work, leaving 22,488. The registered extras were slots 32 and 33, both generation 1. The same results held at epochs 1 and 21.

| Matcher contacts | Authored | Descendant |
| --- | --- | --- |
| Endpoints only | Anchor flip | No match |
| Endpoints and one state-1 extra | Anchor flip | No match |
| Endpoints and two state-0 extras | Anchor flip | No match |
| Endpoints and two extras in states 1 and 0 | Anchor flip | Anchor flip |

The descendant has a narrower match domain under these prescribed inputs. One extra in state 1 fails the distinct-primitive requirement. Two extras in state 0 fail the state-1 requirement. The assay establishes a persistent difference from the authored response on this registered input set. Natural exposure to such restricted contact lists and population-level effects remain unmeasured.

Committing clones agreed with all 16 trials and used the recorded contact lists in scheduler order. The new and earlier reports reproduced byte for byte. Local evidence is in `runs/e02-flat-contact-context-001/report.sexp`, SHA-256 `994230c0b82deea3b09281acb43f0e8d89d24d9d578c255824bed9308e9afbab`.

## Native scheduler exposure

Follow the same E02 seed-101 carrier from the end of upkeep epoch 1 through epoch 21. Count every native root proposal that selects its registered generation. In the version-17 subset, classify a proposal as funded when its payer has at least two active tokens before the attempt. This pays the attempt and single flip. Compare the first funded proposal and every fourth funded proposal thereafter.

For each comparison, temporarily install the verified authored encoding and preview it on the selected anchor with the actual scheduler contacts, payer pool, and matcher seed. Restore the carrier and PRNG before the original proposal runs. Keep native outcomes and all sampled rows, including exhausted and unstarted comparisons if the 348,653-work cap is reached. The cap covers preparing the replacement and staging each comparison. The production replay and proposal counting are outside that meter.

Use the same original root graph throughout. A checksum comparison with an ordinary replay checks that the exposure audit leaves the production trajectory intact. The sample is systematic within one trajectory.

```sh
sbcl --noinform --script scripts/e02-flat-probe.lisp native-exposure
```

The sampled audit used 8,162 work. A separate complete census uses the same carrier, checkpoints, comparison, and work cap, with every funded version-17 proposal assigned a comparison. The sampled result stays archived.

```sh
sbcl --noinform --script scripts/e02-flat-probe.lisp native-exposure-full
```

The scheduler selected the carrier 9,090 times. It was version 17 at every selection. Of those proposals, 8,898 had fewer than two active tokens at the payer. Both encodings agreed on all 192 funded proposals.

| Authored result | Descendant result | Funded proposals |
| --- | --- | ---: |
| Staged anchor flip | Committed anchor flip | 61 |
| No match | No match | 88 |
| Permission denied | Permission denied | 43 |

The complete census used 28,430 work. The narrower response measured under restricted contacts produced zero differences on the funded proposals observed in this trajectory. An independent pass reconstructed scheduler draws and reran all 192 authored trials on committing clones. An ordinary replay reproduced the trial's terminal checkpoint checksum.

Both exposure reports reproduced byte for byte. Local evidence is in `runs/e02-native-exposure-001/report.sexp` and `runs/e02-native-exposure-full-001/report.sexp`, with SHA-256 values `b195394a30361813c49d996d0cab8e194dd1993c11e9446057ff51b78a7ef49a` and `90f860b4753765670c48cc2082d77a6fdc05a5abd2199dcfeccc9ef14bf11f55`.
