# Recursive Hypergraph Chemistry

A research simulator for finite, locally interacting hypergraphs with recursive containment and editable physical rules. The research question is whether paid local edits can yield behaviors that persist and support later innovations.

The engine runs physical ribbons against a flat hypergraph. It includes fast resource epochs, upkeep and dissolution, exact checkpoint replay, and paid ribbon edits under the strict decoder. The [revised research plan](docs/research-plan.md) defines the staged experiments. The [current engine semantics](docs/semantics.md) describe the transaction API and the scope of the fixture results.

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

The M3 fixtures exercise role changes, root movement, self-modification, and one- to four-token splices. They use authored worlds. The forgiving decoder, complete seed catalog, provenance, and E02 comparison are still pending.
