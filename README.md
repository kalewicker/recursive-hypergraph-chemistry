# Recursive Hypergraph Chemistry

A research simulator for finite, locally interacting hypergraphs with recursive containment and editable physical rules. The research question is whether paid local edits can yield behaviors that persist and support later innovations.

M1 adds a flat graph store, conserved patch resources, and atomic edits to the deterministic M0 foundation. The [revised research plan](docs/research-plan.md) defines the staged experiments. The [current engine semantics](docs/semantics.md) describe the transaction API and the scope of the fixture results.

## Run the fixtures

Use 64-bit SBCL with bundled ASDF. From the repository root:

```sh
sbcl --noinform --script scripts/rhg.lisp test
sbcl --noinform --script scripts/rhg.lisp validate configs/E00.sexp
sbcl --noinform --script scripts/rhg.lisp run --config configs/E00.sexp
```

The run reports 100 empty attempts and zero commits. The seed and absolute attempt limit come from the manifest. The validator currently admits the schema-2 E00 empty-world profile with explicit zero inventory. Invalid manifests and failed checks produce a nonzero exit status.

The tests cover fixed SplitMix64 and FNV-1a-64 vectors, bounded sampling, one million inlined draws with SBCL's allocation counter, and F00 clock advancement without random draws or commits.

The M1 fixtures exercise paid graph edits directly through the transaction API. They check ports and torus locality, rollback and generation reuse, exact resource costs, and conservation across 4,096 seeded transactions.
