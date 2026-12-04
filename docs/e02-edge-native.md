# Late native E02 edge expression

Follow seed 102, slot `(284 1)`, and the signature first observed at upkeep epoch 3 with digest `10397578543440268790`. Census every root proposal for that generation from immediately after the epoch 23 boundary through the attempt that completes epoch 35. These are native attempts 376,833 through 573,440, inclusive. Epoch 23 is the candidate's 20-epoch signature retention deadline. The census keeps all native anchors, payer patches, resources, ordered contacts, and scheduler and matcher draws. It makes no resource transfers and imports no earlier matcher states.

Record the signature match and pre-fee balances for every proposal. Tabulate zero versus positive matter in three active-energy bands: zero, one to three, and four or more. A single edge addition needs one free matter unit and four active tokens including the attempt fee. Stage a matched pair on **every** proposal that meets both resource gates and has the registered signature. Use the original authored comparator for the same carrier and restore the matcher state before the native attempt. Apply the same single port-zero edge readout used in the [checkpoint follow-up](e02-edge-retention.md). A native contrast requires a committed descendant edge and a different partner in the authored preview, with both encodings meeting that readout.

Observe every actual target commit, including proposals outside the comparison gate. Record its committed port-zero partner when present and track the eligible, compared, unavailable, and unstarted counts. The comparison cap is 347,170 work units for carrier reconstruction and staged pairs. Native trajectory work and lineage readouts are outside that cap. At each upkeep boundary from epoch 23 onward, record whether the registered signature is present. Verify the epoch 24 and 35 checksums against the prior native trajectory. This measures spontaneous expression for one candidate on one development trajectory. The [matter-transfer diagnostic](e02-edge-matter.md) remains a separate observation under supplied resources.

```sh
sbcl --noinform --script scripts/e02-edge-retention.lisp native
```

## Results

All 5,465 proposals and all 13 boundary observations had the registered signature. Seventeen proposals met both resource gates. All 17 received paired comparisons, using 25,256 of 347,170 work units.

| Opening active tokens | Zero free matter | Positive free matter |
| --- | ---: | ---: |
| 0 | 1,889 | 3,423 |
| 1–3 | 21 | 3 |
| 4 or more | 112 | 17 |

Seven proposals committed a port-zero edge in the native trajectory, all in payer patch 10 and all to partner `(100 1)`. The authored rule also committed on those seven inputs. It chose the same partner twice and a different partner five times. Both encodings returned `:no-match` on the ten remaining comparisons. No proposal outside the gate committed. The five contrasts therefore occurred on 5 of 17 jointly funded proposals and 5 of 5,465 target proposals in this window.

| Native attempt | Anchor | Authored partner | Native descendant partner |
| ---: | --- | --- | --- |
| 438,327 | `(162 1)` | `(97 1)` | `(100 1)` |
| 450,596 | `(175 1)` | `(105 1)` | `(100 1)` |
| 458,820 | `(171 1)` | `(105 1)` | `(100 1)` |
| 475,137 | `(170 1)` | `(106 1)` | `(100 1)` |
| 557,220 | `(174 1)` | `(101 1)` | `(100 1)` |

These are spontaneous edge-choice differences relative to the original rule on this development trajectory. The three fixed late replays in the earlier follow-up all lacked matter. The native census captures distinct proposals where the payer had matter available. The broader E02 endpoint still requires the full authored baseline and an independent editable/frozen comparison.

A plain scheduler replay independently reconstructed all 5,465 proposal records and the terminal checksum. Committing clones verified all 34 comparison branches. A repeat produced a byte-identical report, and both earlier checkpoint reports also reproduced byte for byte.

Local evidence is in `runs/e02-edge-native-001/report.sexp`, with SHA-256 `8d900038012cd27a0ddc9409ae85b04e72d02caf01de793f120d06d85816d2b4`.

The five confirmed contrasts were subsequently replayed against all nine installed encodings. [Authored repertoire comparison](e02-edge-authored-baseline.md)
