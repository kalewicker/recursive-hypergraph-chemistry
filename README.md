# Recursive Hypergraph Chemistry

A research simulator for finite, locally interacting hypergraphs with recursive containment and editable physical rules. The research question is whether paid local edits can yield behaviors that persist and support later innovations.

The M0 release implements deterministic random utilities, a literal E00 manifest, and the empty-world attempt clock. The [revised research plan](docs/research-plan.md) defines the staged experiments. M1 adds the graph store, ledgers, and transactions.

## Run M0

Use 64-bit SBCL with bundled ASDF. From the repository root:

```sh
sbcl --noinform --script scripts/rhg.lisp test
sbcl --noinform --script scripts/rhg.lisp validate configs/E00.sexp
sbcl --noinform --script scripts/rhg.lisp run --config configs/E00.sexp
```

The run reports 100 empty attempts and zero commits. The seed and absolute attempt limit come from the manifest. The validator currently admits the schema-2 E00 empty-world profile with explicit zero inventory. Invalid manifests and failed checks produce a nonzero exit status.

The tests cover fixed SplitMix64 and FNV-1a-64 vectors, bounded sampling, one million inlined draws with SBCL's allocation counter, and F00 clock advancement without random draws or commits.
