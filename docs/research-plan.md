# Recursive Hypergraph Chemistry
## Implementation and experimental research plan for SBCL / Common Lisp

**Version:** 0.3 review draft (retains the v0.2 ribbon ISA) · November 2026\
**Project identifier:** `rhg`\
**Research objective:** discover whether a finite, locally interacting, recursively organized substrate can invent useful rules, retain innovations, and repeatedly construct new functional levels of organization without a global fitness function or a designer-specified sequence of evolutionary transitions.

---

## 0. Executive summary and implementation decisions

Build a universe whose vertices are either primitive atoms or composite vertices containing another hypergraph. Hyperedges connect vertices through ports within a local scope. Composites expose selected interfaces to their surroundings. Rules are physical, mutable graph structures in the same universe, encoded as 1D doubly-linked token ribbons and interpreted by a fixed, small metacircular-style rewrite machine. They can construct other rules, splice fragments from neighboring carriers, reorganize boundaries, and compose existing behaviors into new operations. All transformations consume bounded resources and respect matter conservation, locality, and containment invariants.

The simulator is an experimental instrument, not an evolutionary optimizer. A separate observer measures hierarchy, causal integration, novelty, behavioral composition, and resource use. The observer never chooses which structures survive. A separate experiment runner may select configurations for subsequent independent runs, but it cannot intervene in a production trajectory.

Common Lisp is especially appropriate because program representations, symbolic pattern matching, and transformations of syntax are natural to express. SBCL also permits incremental development at a REPL and native compilation of ordinary host code. However, unrestricted Common Lisp evaluation would give evolved rules access to the entire host, violate locality and resource accounting, and make experiments difficult to reproduce. **The universe will therefore evolve graph-encoded programs in a restricted DSL (`v0.2-ribbon`), not arbitrary host Lisp.** Lisp is the implementation language and the human-facing notation for that DSL. The same physical encoding must be used by generated and seeded rules.

### Initial decisions (all scientifically revisable)

| Concern | v0.2 decision | Later comparison |
|---|---|---|
| Base case | Primitive atoms with 1-bit state, 6-bit role tag (`0..63`), 4 fixed ports, and fixed mass | Connectivity-only atoms; binary-encoded tags; other port counts |
| Syntax | 1D doubly-linked token ribbon (`P1 -> P0`) inside a carrier scope; 64-symbol packed byte ISA (`v0.2-ribbon`) | Strict vs. forgiving decoding; tree-structured or binary encodings |
| Containment | A rooted tree of scopes; no containment cycles or shared ownership | Alternative containment models only in a separate experiment |
| Interaction | Port-mediated local hyperedges, undirected incidence with explicit directional port roles where needed | Directed and other hyperedge semantics |
| Dynamics | Discrete asynchronous proposal/commit events; fast resource epochs ($4,096$) and upkeep epochs ($16,384$) | Alternative local clocks and schedules |
| Matter | Fixed total primitive mass ($16,384$); recyclable inactive matter | Open matter flux with a strict ledger |
| Energy | Integer active/spent tokens ($131,072$), gradient root waste diffusion, uniform passive membrane seepage | Zero-seepage strict membranes; resource-free diagnostic |
| Spatial mobility | Fixed $16 \times 16$ toroidal root patches with paid `OP_MOVE` ($2\text{ U}$) | Passive random-walk diffusion of unbonded primitives; static-patch ablation |
| Rule execution | Bounded anchored matcher, transactional overlay, flat bytecode IR | Optional JIT or alternative matcher heuristics |
| Hierarchy | Locally generated `OP_ENCAP2` / `OP_RELEASE` operations, including parent-binding redirection | Random and flat controls |
| Abstraction | Physically instantiated callable modules (`OP_CALL`/`OP_RET`); reference semantics before optimization | Endogenous macros, guarded compiled plans |
| Initialization | Random matter plus a concrete 9-rule B1 seed catalog placed in 16 source patches | B0 random-only, B0-G nucleation, B2 positive fixtures |
| Platform | Zero-dependency SBCL + ASDF for `rhg/core` and `rhg/engine`; optional Python/R scripts for post-hoc stats/plots | Optional inspection/visualization integrations |
| Scaling | Single-threaded deterministic reference engine; independent seeds via OS worker processes | Within-world parallelism only if T4 profiling demands it |
| Output | RFC CSV tables, versioned checkpoints, optional event export, one consolidated Markdown report | Independent cross-substrate evaluation |

The numerical defaults in this document are calibrated starting hypotheses verified against an explicit $t = 0$ matter and energy balance sheet, not final empirical truths. No result is promised. A fixed computational substrate cannot literally have no laws; what is being tested is whether its *effective local laws* and higher-level organization can become endogenous.

---

## 1. Research questions and falsifiable hypotheses

**H1: Local rule invention.** Mutable graph-encoded rules yield more retained, causally useful behavioral innovations than fixed rules under matched resource and compute budgets.

**H2: Functional hierarchy.** Recursive encapsulation yields greater functional depth and collective capability than a flat representation or size-matched random encapsulation. Mere tree depth is not evidence.

**H3: Cumulative abstraction.** Reusable, causally grounded callable operations increase the retention and recombination of innovations compared with equally expressive systems forced to expand elementary operation sequences.

**H4: Anti-blob mechanism.** Local resource constraints, edge costs, selective interfaces, passive seepage ceilings, and boundary dissolution improve functional differentiation relative to ablations, rather than merely reducing the size or activity of the world.

**H5: Endogenous variation.** Local rule-generating structures eventually contribute a larger fraction of retained innovations than exogenous perturbation, including changes to how rules are generated.

**H6: Repeated transitions.** Higher-order functional units arise from already functional units, with measurable new capabilities at two or more successive transitions, and continue to appear as time and scale increase.

Null outcomes include freezing, homogeneous replication, random churn, ornamental nesting, increasingly expensive syntax without new behaviors, and parasitic rule proliferation. A negative result is scientifically useful if the engine passes its controls and the failure can be localized. Finite experiments cannot establish open-ended evolution for infinite time.

### 1.1 Non-goals

- Do not hard-code organisms, genomes, reproduction, goals, learning agents, or species.
- Do not reward novelty, nesting, graph size, compression, or evaluator scores in the physics.
- Do not introduce a privileged rule that recognizes a useful structure and promotes it, or exempt rule carriers from the resource ledger.
- Do not optimize for arbitrary benchmark tasks inside the world. External probes are diagnostic.
- Do not attempt to reproduce real thermodynamics; the token economy is an abstract, auditable model.
- Do not start with a GPU backend, GUI framework, distributed world, or arbitrary host-code evolution.

---

## 2. Architecture and repository layout

Use a single ASDF project split into small systems. Keep the core deterministic, zero-dependency, and strictly independent of presentation and metrics. Dependencies run downward, never from the world into the evaluator.

```text
rhg/
  rhg.asd
  README.md
  LICENSE
  docs/
    semantics.md                 # authoritative model and version history
    rule-isa.md                  # v0.2-ribbon grammar, costs, validation, opcodes
    experiment-protocol.md
    decisions/                   # ADRs, including rejected substrate changes
  src/
    util/                        # unboxed SplitMix64 PRNG, FNV-1a-64, stable ordering
    store/                       # dense entity vectors, ports, scopes, patches
    physics/                     # token ledger, matter, sources, seepage, upkeep
    tx/                          # reusable overlay, validation, commit, rollback
    rule/                        # ribbon codec, strict/forgiving decoder, matcher, VM
    world/                       # active-scope scheduler, lifecycle, B0/B1/B2 init
    causal/                      # event dependency trace, provenance
    snapshot/                    # read-only snapshot schema, checkpoint/replay
    abstraction/                 # local callable modules, bytecode cache
    observer/                    # snapshot observer and dual counterfactual probes
    metrics/                     # structural, functional, causal, novelty metrics
    experiments/                 # manifests, ablations, process pool runner
    report/                      # RFC CSV and consolidated Markdown writer
    cli/                         # command dispatch, config validation, exit status
  analysis/                      # optional Python/R scripts for Holm, bootstrap, plots
  tests/
    fixtures/                    # hand-built worlds (F00-F23) and expected traces
    unit/ property/ replay/ integration/ regression/
  scripts/
    rhg.lisp                     # SBCL script entrypoint
    smoke.sh
  configs/
    defaults.sexp
    E00.sexp ... E08.sexp
    controls/
  runs/                          # gitignored; immutable run directories
```

ASDF systems: `rhg/core`, `rhg/engine`, `rhg/observer`, `rhg/experiments`, `rhg/cli`, `rhg/tests`; the root `rhg` loads the CLI and engine. Use packages with explicit exported interfaces and no circular system dependencies. `rhg/observer` consumes immutable snapshots and a probe-execution interface, never mutable engine internals. Keep the snapshot representation clean enough that cross-substrate generic adapters can be layered on later without premature CLOS abstraction before RHG produces behaviors worth comparing.

### 2.1 Core API contract (illustrative Lisp signatures)

```lisp
(make-world config seed)                     ; world
(step-world world)                           ; event-result, including failed attempts
(run-world world attempt-limit)              ; run-summary
(snapshot-world world)                       ; immutable observation snapshot
(validate-world world)                       ; t or signals invariant-error
(begin-tx world scope-id payer-kind payer-id); reusable transaction overlay
(propose-match world carrier anchor budget)  ; match-result or failure code
(execute-rule world tx carrier bindings)     ; :commit-ok or failure code
(commit-tx world tx)                         ; committed event or failure
(encode-ribbon tx scope-id token-bytes)      ; physical rule carrier ID
(decode-ribbon world carrier-id mode)        ; rule-cache (valid or :inert)
(checkpoint-world world pathname)
(restore-world pathname)
(observe observer snapshot interval-events)
(run-probe snapshot probe-spec seed budget)  ; isolated or in-situ counterfactual probe
```

Use `defstruct` with typed raw slots and dense adjustable vectors for hot inner loops; reserve CLOS generic functions for high-level observer/probe extension points where dispatch overhead is irrelevant.

---

## 3. Formal universe model

### 3.1 Recursive definition

Let a primitive atom be an instance of a finite base type $A$. A scope is a finite hypergraph $G = (V, E, P)$, where $V$ consists of primitive instances and composite instances, $E$ is a collection of hyperedge instances, and $P$ describes exposed interfaces. A composite $v$ owns exactly one child scope $G(v)$. Containment is a finite rooted tree at every instant. There is no fixed ontological upper layer and no unbounded allocation in one event.

The root scope has no owner. A primitive has no child scope. A composite can contain primitives, other composites, rule carriers, and ordinary hyperedges. Rules and edges can participate in causal cycles, but ownership cannot. IDs distinguish two instances of identical structural type. Parallel hyperedges are allowed if they represent distinct connections, and each carries its own cost. Repeated endpoints within one hyperedge are disallowed in v0.2.

Define containment depth $D(v)$ as the number of composite ancestors. Define subtree matter $M(v)$ as the sum of mass held in descendant atoms and explicit edge/boundary construction material, including $v$'s shell. Never sum recursively aggregated balances into the global ledger.

### 3.2 Primitive, shell, and matter

- Every active primitive holds $1$ unit of matter, a $1$-bit `state` (`0` or `1`), a $6$-bit `role` (`0..63`, where `0` is ordinary `DATA` and `1..63` are ISA tokens), and $4$ fixed port slots (`P0..P3`). Role changes require an explicit paid physical edit (`OP_SETROLE` or `OP_EDIT_DATA`). Compare against binary-encoded tags in a later branch.
- A composite is a shell containing a child scope. Creating the shell requires $1$ unit of local inactive matter. Its shell and interface bindings are physical overhead, not free bookkeeping.
- A hyperedge occupies $1$ construction matter unit regardless of arity; arity is additionally priced in active energy ($(1 + \text{arity})\text{ U}$). A boundary binding also occupies $1$ matter unit.
- Port identity is `(vertex-id, slot-index)`. A slot supports at most one incident hyperedge in its owning scope. Composite exterior ports support up to $8$ slots (`P0..P7`), allocated by explicit paid bindings.
- Inactive matter is a locally held integer pool, not a vertex and not directly pattern-matchable. Creating and dissolving atoms, edges, shells, and bindings transfers matter between the local pool and active inventory. Matter cannot appear out of nowhere.
- All syntax ribbon atoms, edges, shells, and carrier bindings are charged by the exact same ledger. A `rule-cache` is host metadata and cannot hold uncharged world objects.

### 3.3 Scope and port rules

A normal hyperedge belongs to one scope. Every endpoint must be a live direct child of that scope, not an arbitrary descendant. Each endpoint references a valid available port. Cross-boundary communication must pass through an interface binding from a composite's exterior port to an explicitly exposed interior endpoint.

For v0.2, an interface binding is one-to-one, directional permissions are `:in`, `:out`, or `:both`, and each binding reserves its target interior port. The interior target is a direct child of the composite's child scope (which may itself be a child composite's exposed port, allowing multi-level signals one hop at a time). Interior bindings may not point upward or bypass a scope. A port reserved as an interface target cannot simultaneously be used by a local edge. Exterior port attachment and its inward binding are separate incidences.

A signal is a $1$-bit payload stored in a port's $1$-slot mailbox. Signals travel one edge or binding per primitive operation (`OP_SEND` / `OP_RECV`). No implicit transitive traversal, unlimited queues, or cross-boundary pattern matching. A port with a full mailbox rejects further signals (`:blocked-port`). Broadcasting across an arity-$k$ edge charges $1\text{ U}$ per recipient. The root is an ordinary scope partitioned into local patches, not an omniscient actor.

### 3.4 Required invariants (assert after every commit in debug mode)

1. Each live vertex is listed in exactly one parent scope (and exactly one root patch if direct child of root); each non-root scope has exactly one live composite owner.
2. The containment relation is acyclic and every live scope is reachable from the root.
3. Every edge and endpoint obeys its local scope, arity, radius-1 (at root), and port capacity constraints.
4. Each interface binding obeys direction, ownership, reservation, and liveness constraints.
5. No dangling live rule references, invalid generations, or unaccounted physical syntax.
6. All integer resource balances are nonnegative; global matter ($M_{\text{total}}$) and energy ($N_{\text{total}}$) ledgers balance exactly.
7. Failed transactions change no world structure, except their explicitly accounted base attempt fee, PRNG advancement, clock, and diagnostic counters.
8. IDs carry generations that invalidate stale handles; no accidental aliasing after deletion.
9. Rule caches, active-anchor tables, and adjacency indexes match authoritative storage, or are marked invalid and rebuilt before use.
10. Simulation order, PRNG state, and configuration determine the next event; wall clock and hash table iteration do not.

---

## 4. Physical store, SBCL data structures, and local patches

Represent nesting through dense integer IDs, never recursive Lisp object pointers. Use `defstruct` with typed slots and flat adjustable vectors so SBCL avoids heap boxing in the inner loop. Keep cons-cell allocation at zero per PRNG draw, match check, and transaction attempt in production mode.

### 4.1 M0 Foundation: Zero-Consing SplitMix64 PRNG and FNV-1a-64 (`src/util/`)

On 64-bit SBCL, `fixnum` is `(signed-byte 63)`, so an untyped `(unsigned-byte 64)` struct slot heap-allocates a bignum on every call. Storing the state in a typed raw `(unsigned-byte 64)` struct slot allows SBCL to perform unboxed 64-bit modular arithmetic in registers. Assert `0 bytes consed` over $10^6$ draws in M0 unit tests.

```lisp
;;;; src/util/prng.lisp
(defpackage #:rhg.util
  (:use #:cl)
  (:export #:u64 #:u32 #:u8 #:role-code #:slot-index #:entity-id #:+no-id+
           #:prng #:make-prng #:prng-state #:copy-prng
           #:splitmix64-next #:rng-below #:derive-seed #:fnv1a-64-bytes))

(in-package #:rhg.util)

(deftype u64 () '(unsigned-byte 64))
(deftype u32 () '(unsigned-byte 32))
(deftype u8 () '(unsigned-byte 8))
(deftype role-code () '(unsigned-byte 6))
(deftype slot-index () '(unsigned-byte 3))
(deftype entity-id () '(unsigned-byte 32))

(defconstant +no-id+ #xFFFFFFFF)
(defconstant +u64-mask+ #xFFFFFFFFFFFFFFFF)

(defstruct (prng (:constructor %make-prng (state)))
  (state 0 :type (unsigned-byte 64)))

(defun make-prng (seed)
  (declare (type (unsigned-byte 64) seed))
  (%make-prng seed))

(declaim (ftype (function (prng) (unsigned-byte 64)) splitmix64-next))
(defun splitmix64-next (rng)
  (declare (optimize (speed 3) (safety 1))
           (type prng rng))
  (let* ((s (logand +u64-mask+ (+ (prng-state rng) #x9E3779B97F4A7C15)))
         (z s))
    (declare (type (unsigned-byte 64) s z))
    (setf (prng-state rng) s)
    (setf z (logand +u64-mask+ (* (logxor z (ash z -30)) #xBF58476D1CE4E5B9)))
    (setf z (logand +u64-mask+ (* (logxor z (ash z -27)) #x94D049BB133111EB)))
    (logxor z (ash z -31))))

(declaim (ftype (function (prng (integer 1 #xFFFFFFFFFFFFFFFF))
                          (unsigned-byte 64))
                rng-below))
(defun rng-below (rng limit)
  "Unbiased integer in [0, limit) via rejection sampling."
  (declare (optimize (speed 3) (safety 1))
           (type prng rng)
           (type (integer 1 #xFFFFFFFFFFFFFFFF) limit))
  (let ((threshold (mod (logand +u64-mask+ (- limit)) limit)))
    (declare (type (unsigned-byte 64) threshold))
    (loop for r of-type (unsigned-byte 64) = (splitmix64-next rng)
          when (>= r threshold)
            do (return (mod r limit)))))

(defun derive-seed (root-seed domain-tag)
  "Derive independent stream seeds (init, sim, probe) with domain separation."
  (declare (type (unsigned-byte 64) root-seed domain-tag))
  (let ((tmp (make-prng (logxor root-seed domain-tag))))
    (splitmix64-next tmp)))

(defun fnv1a-64-bytes (bytes &optional (start 0) (end (length bytes)))
  "Deterministic FNV-1a-64 digest over an (unsigned-byte 8) vector."
  (declare (optimize (speed 3) (safety 1))
           (type (simple-array (unsigned-byte 8) (*)) bytes)
           (type fixnum start end))
  (let ((h #xCBF29CE484222325))
    (declare (type (unsigned-byte 64) h))
    (loop for i of-type fixnum from start below end do
      (setf h (logxor h (aref bytes i)))
      (setf h (logand +u64-mask+ (* h #x100000001B3))))
    h))
```

### 4.2 M1 Physical Store, Ports, Patches, and Ledger (`src/store/`, `src/physics/`)

All entity IDs are dense `u32` indices into resizable vectors, paired with `generation` counters to catch stale handles. Ports are stored in a flat contiguous `ports` vector indexed by `(vertex-port-start v) + slot`, giving $O(1)$ inverse adjacency lookup without allocating per-vertex sub-arrays.

```lisp
;;;; src/store/store.lisp
(defpackage #:rhg.store
  (:use #:cl #:rhg.util)
  (:export #:vertex #:port-record #:scope #:patch #:hedge
           #:interface-binding #:rule-cache #:ledger #:world
           #:pack-token #:token-role #:token-state
           #:make-vertex #:make-port-record #:make-scope #:make-patch
           #:make-hedge #:make-interface-binding #:make-rule-cache
           #:make-ledger #:make-world-store))

(in-package #:rhg.store)

(declaim (inline pack-token token-role token-state))
(defun pack-token (role state)
  (declare (type role-code role) (type bit state))
  (logior (ash state 6) role))

(defun token-role (byte)
  (declare (type u8 byte))
  (logand byte #x3F))

(defun token-state (byte)
  (declare (type u8 byte))
  (ldb (byte 1 6) byte))

(defstruct vertex
  (id 0 :type entity-id)
  (generation 0 :type u32)
  (alive-p nil :type boolean)
  (kind :atom :type (member :atom :composite))
  (parent-scope +no-id+ :type entity-id)
  (patch-id +no-id+ :type entity-id)     ; valid iff parent-scope = 0 (root)
  (child-scope +no-id+ :type entity-id)  ; valid iff kind = :composite
  (state 0 :type bit)
  (role 0 :type role-code)
  (port-start 0 :type u32)               ; offset into world-ports vector
  (port-count 4 :type (unsigned-byte 4)) ; 4 for :atom, 8 for :composite
  (anchor-pos +no-id+ :type u32)         ; index in world-active-anchors or +no-id+
  (version 0 :type u32))

(defstruct port-record
  (edge-id +no-id+ :type entity-id)      ; incident local hyperedge or +no-id+
  (binding-id +no-id+ :type entity-id)   ; interface reservation or +no-id+
  (has-signal-p nil :type boolean)
  (signal-bit 0 :type bit))

(defstruct scope
  (id 0 :type entity-id)
  (owner-vertex +no-id+ :type entity-id) ; +no-id+ for root scope (id = 0)
  (parent-scope +no-id+ :type entity-id)
  (alive-p nil :type boolean)
  (collapsing-p nil :type boolean)
  (children (make-array 0 :element-type 'entity-id :adjustable t :fill-pointer 0))
  (edges (make-array 0 :element-type 'entity-id :adjustable t :fill-pointer 0))
  (interfaces (make-array 0 :element-type 'entity-id :adjustable t :fill-pointer 0))
  (carriers (make-array 0 :element-type 'entity-id :adjustable t :fill-pointer 0))
  (matter-pool 0 :type u32)
  (energy 0 :type u32)
  (spent 0 :type u32)
  (upkeep-failures 0 :type u8)
  (version 0 :type u32))

(defstruct patch
  (id 0 :type entity-id)
  (x 0 :type (unsigned-byte 8))
  (y 0 :type (unsigned-byte 8))
  (source-rate 0 :type u32)
  (matter-pool 0 :type u32)
  (energy 0 :type u32)
  (spent 0 :type u32)
  (children (make-array 0 :element-type 'entity-id :adjustable t :fill-pointer 0))
  (carriers (make-array 0 :element-type 'entity-id :adjustable t :fill-pointer 0)))

(defstruct hedge
  (id 0 :type entity-id)
  (generation 0 :type u32)
  (alive-p nil :type boolean)
  (scope-id 0 :type entity-id)
  (payer-kind :patch :type (member :patch :scope))
  (payer-id 0 :type entity-id)
  (arity 2 :type (integer 2 8))
  (endpoint-verts (make-array 8 :element-type 'entity-id :initial-element +no-id+)
                  :type (simple-array entity-id (8)))
  (endpoint-slots (make-array 8 :element-type 'u8 :initial-element 0)
                  :type (simple-array u8 (8)))
  (upkeep-failures 0 :type u8)
  (version 0 :type u32))

(defstruct interface-binding
  (id 0 :type entity-id)
  (generation 0 :type u32)
  (alive-p nil :type boolean)
  (composite-id 0 :type entity-id)
  (outer-slot 0 :type slot-index)
  (inner-vertex 0 :type entity-id)
  (inner-slot 0 :type slot-index)
  (direction :both :type (member :in :out :both))
  (upkeep-failures 0 :type u8)
  (version 0 :type u32))

(defstruct rule-cache
  (carrier-id +no-id+ :type entity-id)
  (encoding-version 0 :type u32)
  (status :stale :type (member :stale :valid :inert))
  (decoder-mode :forgiving :type (member :strict :forgiving))
  (root-flag 0 :type bit)
  (num-regs 2 :type (integer 2 8))
  (signature 0 :type u64)
  (raw-ribbon (make-array 0 :element-type 'u8) :type (simple-array u8 (*)))
  (patterns (make-array 0 :element-type 'u8) :type (simple-array u8 (*)))
  (guards (make-array 0 :element-type 'u8) :type (simple-array u8 (*)))
  (ops (make-array 0 :element-type 'u8) :type (simple-array u8 (*))))

(defstruct ledger
  (m-total 0 :type u32)
  (n-total 0 :type u32)
  (active-atoms 0 :type u32)
  (active-shells 0 :type u32)
  (active-edges 0 :type u32)
  (active-bindings 0 :type u32))

(defstruct world
  (physics-version 2 :type u32)
  (decoder-mode :forgiving :type (member :strict :forgiving))
  (config nil)
  (rng (make-prng 1) :type prng)
  (attempt-clock 0 :type u64)
  (fast-epoch 0 :type u64)
  (upkeep-epoch 0 :type u64)
  (work-total 0 :type u64)
  (ledger (make-ledger) :type ledger)
  (grid-w 16 :type (unsigned-byte 8))
  (grid-h 16 :type (unsigned-byte 8))
  (vertices (make-array 0 :adjustable t :fill-pointer 0))
  (ports (make-array 0 :adjustable t :fill-pointer 0))
  (scopes (make-array 0 :adjustable t :fill-pointer 0))
  (patches (make-array 0 :adjustable t :fill-pointer 0))
  (hedges (make-array 0 :adjustable t :fill-pointer 0))
  (bindings (make-array 0 :adjustable t :fill-pointer 0))
  (rule-caches (make-array 0 :adjustable t :fill-pointer 0))
  ;; Dense live-anchor table restricted to active scopes (O(1) deterministic swap-remove)
  (active-anchors (make-array 0 :element-type 'entity-id :adjustable t :fill-pointer 0))
  (scratch-tx nil))
```

### 4.3 M1 Reusable Transaction Overlay (`src/tx/`)

To avoid allocating overlay objects on every attempted reaction, `world-scratch-tx` holds a single preallocated `tx-overlay` whose fill pointers are reset to `0` at `begin-tx`. All tentative edits, pool reservations, and temporary handles are staged in flat scratch vectors and committed atomically only after full validation.

```lisp
;;;; src/tx/tx.lisp
(defpackage #:rhg.tx
  (:use #:cl #:rhg.util #:rhg.store)
  (:export #:tx-edit #:pool-delta #:tx-overlay #:make-tx-overlay #:reset-tx))

(in-package #:rhg.tx)

(defstruct tx-edit
  (op :nop :type keyword)
  (a 0 :type u32)
  (b 0 :type u32)
  (c 0 :type u32)
  (d 0 :type u32)
  (flag 0 :type bit))

(defstruct pool-delta
  (kind :patch :type (member :patch :scope))
  (id 0 :type entity-id)
  (du 0 :type fixnum)       ; active energy delta
  (dw 0 :type fixnum)       ; spent energy delta
  (dm 0 :type fixnum))      ; inactive matter delta

(defstruct tx-overlay
  (active-p nil :type boolean)
  (scope-id 0 :type entity-id)
  (payer-kind :patch :type (member :patch :scope))
  (payer-id 0 :type entity-id)
  (match-fuel-left 256 :type fixnum)
  (vm-fuel-left 512 :type fixnum)
  (edits-left 32 :type fixnum)
  (call-depth 0 :type (integer 0 8))
  (active-carriers (make-array 8 :element-type 'entity-id :initial-element +no-id+)
                   :type (simple-array entity-id (8)))
  ;; Preallocated scratch arrays (fill pointers cleared on reset-tx)
  (edits (make-array 64 :fill-pointer 0 :adjustable t))
  (pool-deltas (make-array 16 :fill-pointer 0 :adjustable t))
  ;; Tentative vertices created within this transaction (negative/high temp IDs)
  (temp-states (make-array 32 :element-type 'u8 :fill-pointer 0))
  (temp-roles (make-array 32 :element-type 'u8 :fill-pointer 0))
  (temp-kinds (make-array 32 :fill-pointer 0))
  ;; Per-attempt scratch candidate buffer for anchored matcher
  (candidates (make-array 64 :element-type 'entity-id :fill-pointer 0)))

(defun reset-tx (tx scope-id payer-kind payer-id)
  (declare (type tx-overlay tx) (type entity-id scope-id payer-id))
  (setf (tx-overlay-active-p tx) t
        (tx-overlay-scope-id tx) scope-id
        (tx-overlay-payer-kind tx) payer-kind
        (tx-overlay-payer-id tx) payer-id
        (tx-overlay-match-fuel-left tx) 256
        (tx-overlay-vm-fuel-left tx) 512
        (tx-overlay-edits-left tx) 32
        (tx-overlay-call-depth tx) 0
        (fill-pointer (tx-overlay-edits tx)) 0
        (fill-pointer (tx-overlay-pool-deltas tx)) 0
        (fill-pointer (tx-overlay-temp-states tx)) 0
        (fill-pointer (tx-overlay-temp-roles tx)) 0
        (fill-pointer (tx-overlay-temp-kinds tx)) 0
        (fill-pointer (tx-overlay-candidates tx)) 0)
  (fill (tx-overlay-active-carriers tx) +no-id+)
  tx)
```

### 4.4 Local patches and spatial mobility

To prevent the root scope from being effectively global, partition it into fixed environmental patches (initially a $16 \times 16$ toroidal grid). Each direct root child belongs to exactly one patch. Each patch holds its own matter/active/spent pool, source rate, and cardinal radius-1 contact neighborhood. Each composite inherits its exterior patch position; its interior scope has its own pool and internal adjacency locality, not a new grid.

Direct root edges are permitted only between vertices in the same or cardinal-adjacent patches (Manhattan distance $\le 1$ on the torus). Their construction matter and upkeep payer are recorded at creation (the anchor patch). Encapsulation at root is restricted to vertices in a single patch so payer changes and spatial movement cannot occur implicitly.

To prevent permanent regional freezing in the 192 non-source patches, v0.2 includes explicit paid root movement (`OP_MOVE`, $2\text{ U}$, moving a vertex one cardinal patch if all incident edges remain within radius 1), plus an explicit optional ablation adding passive random-walk diffusion of unbonded primitives between adjacent patches.

Inside a composite, candidates are selected by bounded graph distance (up to 2 incidence hops) from the anchor/carrier, plus at most 8 explicitly sampled local interior contact candidates when interior contact sampling is enabled. Disconnected vertices are never globally queried.

---

## 5. Resource physics and anti-blob pressure

### 5.1 Ledger and two-timescale dynamics

Maintain two independent conserved currencies: matter $M$ and energy tokens split into active $U$ and spent $W$. Every construction moves matter from a local pool to active physical inventory. Destruction recycles matter to the recorded holder's pool. Energy consumed by events moves from $U$ to $W$ at the paying pool. Environmental sources recycle $W \to U$ at a bounded rate without consuming matter.

For a closed run with fixed $M_{\text{total}}$ and $N_{\text{total}}$:

$$M_{\text{total}} = \sum_{p} M_{\text{pool},p} + N_{\text{atoms}} + N_{\text{shells}} + N_{\text{edges}} + N_{\text{bindings}}$$

$$N_{\text{total}} = \sum_{p} (U_p + W_p)$$

All v0.2 transfers are atomic, requiring no transient in-flight inventory. No tokens are credited for evaluator scores, graph structure, or novelty.

To reconcile smooth energy transport with fair maintenance cycles without exempting rule carriers from the ledger, v0.2 separates two uniform environmental timescales and applies uniform membrane seepage to **all** composites:

1. **Fast Resource Epoch (`4,096` attempts):**
   - **Root waste diffusion:** Between every cardinal neighbor pair on the $16 \times 16$ grid (computed from snapshot deltas in stable pair order), transfer
     $$\Delta W_{\text{transfer}} = \min\!\left(32,\ \left\lfloor \frac{\max(0,\ W_{\text{donor}} - W_{\text{recv}})}{4} \right\rfloor\right).$$
     A source patch with 4 cardinal neighbors can draw up to $128\text{ W/fast-epoch}$, eliminating hydrodynamic bottlenecks.
   - **Root source recycling:** Each of the 64 source patches converts up to $64\text{ W} \to 64\text{ U}$ from its local spent balance.
   - **Uniform composite membrane seepage:** For every live composite scope (deepest-first for heat venting, then top-down for pore inflow, using snapshot deltas):
     - *Outward waste venting:* $\lceil W_{\text{inner}} / 2 \rceil$ spent tokens vent passively to the parent pool ($0\text{ U}$ cost), preventing permanent interior waste lockup.
     - *Inward passive pore diffusion:* Across each exposed `:in` or `:both` binding (including carrier `:exec` and `:code` ports),
       $$\Delta U_{\text{seep}} = \min\!\left(4,\ \left\lfloor \frac{\max(0,\ U_{\text{parent}} - U_{\text{inner}})}{8} \right\rfloor\right)$$
       active tokens diffuse down-gradient into the composite interior.
   - *Settle competing pore requests together.* Take separate opening snapshots for diffusion, recycling, venting and inflow. In each transport substep, arrivals become available in the next substep. For each parent, sum all outgoing requests R. If R exceeds opening U, allocate each pore the floor of U times its request divided by R. Distribute remaining units by largest fractional remainder. Resolve ties by stable binding ID with the starting ID rotated by fast epoch. Apply all deltas together. Fixture: nine empty children with one inward pore each request nine units from a parent holding eight. Eight children receive one each, the parent finishes at zero, and storage order cannot change the result.
2. **Upkeep Maintenance Epoch (`16,384` attempts, every 4 fast epochs):**
   - Collects due edges, bindings, and composite shells, charges upkeep, updates failure streaks, and runs bounded deterministic dissolution.

Two inward-permitted bindings admit at most 32 U per upkeep epoch. Realized inflow depends on gradients and sibling competition. Demand above this ceiling predicts a deficit for an unchanged, unfed structure after reserves run down. Separate arrears for edges, ports and shells allow a structure to shed edges and survive. Measure shell survival and persistence of the original structure separately.

### 5.2 Starting configuration (v0.2 calibrated defaults)

| Parameter | v0.2 Default | Meaning |
|---|---:|---|
| Initial ordinary primitives | $4,096$ | $16$/patch across $256$ root patches |
| Total matter ($M_{\text{total}}$) | $16,384$ | Includes ordinary graph, B1 seeds, and free pool |
| Total energy tokens ($N_{\text{total}}$) | $131,072$ | $25\%$ active ($32,768\text{ U}$), $75\%$ spent ($98,304\text{ W}$) |
| Source patches | $64$ | Deterministic seed-specific sample, recorded |
| B1 seed patches | $16$ | Sampled from the $64$ source patches (prevents desert starvation) |
| Fast resource epoch | $4,096$ attempts | Source recycling, root $W$ diffusion, composite seepage |
| Upkeep maintenance epoch | $16,384$ attempts | Every $4$ fast epochs ($\sim 3$ turns/entity per rent cycle) |
| Source recycling rate | $64\text{ U}$/source/fast epoch | Limited by local spent inventory |
| Root $W$ diffusion | $\min(32, \lfloor \Delta W / 4 \rfloor)$/pair/fast epoch | Snapshot-delta gradient diffusion |
| Composite passive $W$ venting | $\lceil W_{\text{inner}} / 2 \rceil$/fast epoch | Outward heat dissipation to parent pool |
| Composite passive $U$ seepage | $\min(4, \lfloor \Delta U / 8 \rfloor)$/open binding/fast epoch | Down-gradient pore inflow |
| Root contact radius | $1$ | Same patch or 4 cardinal adjacent patches |
| Primitive / composite ports | $4$ / $8$ max | Fixed slots per atom; paid bindings per composite |
| Max hyperedge arity | $4$ | `v0.2-ribbon` exposes arity $2$ and $3$; sweep up to $8$ later |
| Atom / edge / shell / binding upkeep | $0 / 1 / 2 / 1\text{ U}$ per upkeep epoch | Charged to recorded payer (interior pool for shells/bindings) |
| Failed upkeep grace | $4$ consecutive upkeep epochs | Deterministic dissolution after grace |
| Attempt base cost | $1\text{ U}$ | Charged before matching on affordable eligible attempts |
| Match / VM / edit budgets | $256 / 512 / 32$ per event | Shared across nested `OP_CALL` frames |
| Direct membership cap | 64 per child scope and per root patch | Check destination occupancy on ordinary edits. The root spans all patches. Mandatory dissolution may leave a destination over cap. Allow non-increasing edits there and record peak overflow. |

### 5.3 Verified $t = 0$ matter ledger and macro/micro energy balance

#### Matter Ledger at $t = 0$

| Inventory Class | Matter Units | Share of $16,384$ |
|---|---:|---:|
| Initial ordinary primitives ($16$/patch $\times 256$) | $4,096$ | $25.0\%$ |
| Initial ordinary edges ($\sim 0.5$/atom, sparse) | $2,048$ | $12.5\%$ |
| B1 seed carriers ($144$ carriers: $1,408$ atoms, $1,264$ edges, $144$ shells, $288$ bindings) | $3,104$ | $18.9\%$ |
| **Total Active Matter at $t = 0$** | **$9,248$** | **$56.4\%$** |
| **Inactive Matter Pool ($\sim 27.9$/patch)** | **$7,136$** | **$43.6\%$** |

#### Macro Energy Balance Sheet (per Upkeep Epoch = $16,384$ Attempts)

| Line Item | Calculation | Tokens ($\text{U}$) | Share of Max Income |
|---|---|---:|---:|
| **Max World Energy Income** | $64\text{ sources} \times 64\text{ U} \times 4\text{ fast epochs}$ | **$+16,384$** | **$100.0\%$** |
| Ordinary edge upkeep ($t = 0$) | $2,048\text{ edges} \times 1\text{ U}$ | $-2,048$ | $12.5\%$ |
| B1 seed upkeep ($t = 0$) | $1,264\text{ edges} + (144 \times 2)\text{ shells} + 288\text{ bindings}$ | $-1,840$ | $11.2\%$ |
| Reaction base attempt costs | $\sim 30\%$ eligible ($\sim 4,915\text{ attempts}$) $\times 1\text{ U}$ | $-4,915$ | $30.0\%$ |
| Reaction commit edit costs | $\sim 25\%$ of eligible ($\sim 1,230\text{ commits}$) $\times 3\text{ U avg}$ | $-3,690$ | $22.5\%$ |
| **Total Expected Burn at $t = 0$** | Upkeep $+$ Metabolism | **$-12,493$** | **$76.3\%$** |
| **Net Growth Headroom** | Available for new rules, edges, and composites | **$+3,891$** | **$23.7\%$** |

#### Micro Composite Survival Envelope

| Structure | Internal Edges | Open Bindings | Upkeep / Cycle | Max Passive Seepage / Cycle | Outcome Without Active Feeding |
|---|---:|---:|---:|---:|---|
| Lean B1 seed (`S7-MUTATE`) | $6$ | $2$ | $10\text{ U}$ | $32\text{ U}$ | Maximum surplus ($+22\text{ U}$ margin) |
| Largest B1 seed (`S2-BOND`) | $12$ | $2$ | $16\text{ U}$ | $32\text{ U}$ | Maximum surplus ($+16\text{ U}$ margin) |
| Medium evolved rule ($25$ tokens) | $24$ | $2$ | $28\text{ U}$ | $32\text{ U}$ | **Marginal** in rich patches |
| Bloated/nested composite ($40$ edges) | $40$ | $2$ | $44\text{ U}$ | $32\text{ U}$ | Deficit of at least 12 U/cycle while intact |
| Sealed fossil shell ($0$ bindings) | $10$ | $0$ | $12\text{ U}$ | $0\text{ U}$ | Dissolves after four missed shell payments |

### 5.4 Maintenance and disintegration

At each upkeep epoch boundary, collect due objects in stable payer/ID order, rotating the starting offset deterministically per epoch to avoid oldest-first bias. Pay upkeep if affordable and reset failure streak; otherwise increment streak. Queue overdue objects for deterministic cleanup with bounded batch work before normal event scheduling resumes.

Remove overdue edges and bindings first, then shells in deepest-first order. Shell collapse releases direct children and internal edges into the parent scope (or former shell's patch at root), deletes incident exterior edges and bindings, transfers remaining interior pools to the parent, and recycles shell and binding matter. Mark collapsing shells to block concurrent access and verify invariants after each step. Dissolution never deletes descendants, only the failed organizational boundary. Destruction of a nonempty shell by an ordinary rule is forbidden (`OP_RELEASE` first).

### 5.5 Why this may help, and why it may fail

Local costs penalize unused connectivity, finite ports suppress combinatorial edge growth, passive seepage limits un-fed composite size, and disintegration removes unsupported hierarchy. Heterogeneous sources create gradients favoring transport and cooperation without rewarding them via an evaluator. However, cheap inert atoms or simple waste/energy-shuttling motifs might still dominate. Test one explicitly labeled alternative environment with a source unlocked by a fixed local conjunction of independent state/port conditions (*designed reaction complementarity*) compared against unconditional heterogeneous and uniform sources.

---

## 6. Rule representation, `v0.2-ribbon` ISA, and bootstrapping

### 6.1 Code is physical data: the 1D token ribbon

A rule is a physical composite whose interior contains a **singly-ordered, doubly-linked chain of primitive atoms** (a 1D token ribbon). Encoding rules as 1D ribbons instead of cons-tree ASTs with bit-chains cuts carrier size by $\sim 4\times$ (easily fitting inside the 64-node cap) and makes single-token insertion, deletion, substitution, and slice recombination natural, evolvable operations.

- **Packed token byte:** Each syntax atom's 6-bit `role` (`0..63`) and 1-bit `state` (`0..1`) pack into one 8-bit byte (`bit 7 = 0`, `bit 6 = state`, `bits 5..0 = role`). Values `0x00..0x3F` carry `state = 0`; `0x40..0x7F` carry `state = 1`.
- **Ribbon links:** Starting at `token[0] = ROOT`, each link is an arity-2 hyperedge connecting `token[i]:P1` (`next`) to `token[i+1]:P0` (`prev`). Ports `P2` and `P3` of non-root ribbon atoms are unused in v0.2.
- **Consolidated carrier ports (`2` bindings):**
  - **`C:P0` (`:exec`):** Exposed binding (`:in` or `:both`) targeting `ROOT:P0`, structurally guaranteeing `ROOT` has no predecessor edge.
  - **`C:P1` (`:code`, optional):** Exposed binding targeting `ROOT:P2`. Its standard interface direction governs code access without extra metadata: `:out` = readable (`OP_COPY_SLICE` source only), `:in` = writable (`OP_EDIT_DATA` / `OP_COPY_SLICE` destination only), `:both` = readable and writable, unbound = opaque executable carrier. Revocation of `:code` access is therefore an ordinary evolvable `OP_UNBIND`.
- **Execution scope:** A carrier executes in its **parent scope** against local accessible vertices. Its own code is read via the interpreter's fixed execution capability; reading or writing other carriers occurs exclusively through exposed `:code` ports (`OP_EDIT_DATA`, `OP_COPY_SLICE`). There is no global active-rule database and no host repair of invalid carriers.

### 6.2 Static sequential registers and execution caps

Because v0.2 ribbons have no loops or branches, register binding is resolved statically at decode time:

- `V0` = `?self` (the executing carrier `C`)
- `V1` = `?anchor` (the scheduled anchor vertex, or `vArg` during `OP_CALL`)
- `V2..V7` = bound sequentially in ribbon order by `PAT_V`, `PAT_V_ANY`, `PAT_COMP`, `PAT_CARRIER`, `OP_NEWATOM`, and `OP_ENCAP2`.

| Resource / Cap | v0.2 Limit | Enforcement |
|---|---:|---|
| Max ribbon tokens | $64$ | Decode limit (strict `:invalid-carrier` / forgiving truncate) |
| Max pattern binders / pattern edges | $8$ / $8$ | Decode limit |
| Max guards / operations | $16$ / $16$ | Decode limit |
| Max call stack depth | $8$ frames | Runtime rollback (`:vm-budget`); active carrier ID cycle rejected |
| Max primitive edits per top-level event | $32$ | Shared across nested calls (`:vm-budget`) |
| Max matcher candidate checks | $256$ | Shared across nested calls (`:match-budget`) |
| Max VM instructions | $512$ | Shared across nested calls (`:vm-budget`) |
| Frame return bit (`ret-bit`) | $1$ bit (init `0`) | Set by `OP_RET`, tested by `OP_CALL[1]` |

### 6.3 Complete 64-symbol opcode table (`0x00..0x3F`)

Operand types: `v` = register token (`0x24..0x2B`, `V0..V7`); `p` = port-slot token (`0x2C..0x33`, `P0..P7`). All operations consume $1$ VM work unit unless noted.

#### Structural markers (`0x00..0x01`)

| Dec | Hex | Mnemonic | Operands | `state` Bit | Semantics |
|---:|---:|---|---|---|---|
| 0 | `0x00` | `DATA` | — | Data bit | Ordinary non-syntax primitive. Invalid in strict ribbon; skipped as `NOP` in forgiving mode. |
| 1 | `0x01` | `ROOT` | — | `0`: normal<br>`1`: zero-pattern allowed | Mandatory ribbon head (`token[0]`). If `state=1`, carrier may match with zero pattern tokens (operating strictly on `V0`/`V1`). |

#### Pattern matchers (`0x02..0x07`)

Pattern binders are injective (newly bound vertices must be distinct from `V0..V_{k-1}`) and search only the local accessible candidate set.

| Dec | Hex | Mnemonic | Operands | Binds | `state` Bit | Matching Condition |
|---:|---:|---|---|---|---|---|
| 2 | `0x02` | `PAT_V` | — | `Vk` | Required bit (`0`/`1`) | Accessible primitive with `role = 0 (DATA)` and `state = bit`. |
| 3 | `0x03` | `PAT_V_ANY` | — | `Vk` | `0`: primitive only<br>`1`: primitive or composite | Accessible vertex of matching kind (any role, any state). |
| 4 | `0x04` | `PAT_COMP` | — | `Vk` | `0`: any composite<br>`1`: $\ge 1$ exposed port | Accessible composite vertex. |
| 5 | `0x05` | `PAT_CARRIER` | — | `Vk` | `0`: readable (`:out`/`:both`)<br>`1`: writable (`:in`/`:both`) | Accessible composite exposing `P0 (:exec)` and `P1 (:code)` with matching permission. |
| 6 | `0x06` | `PAT_E` | `0`: `v1 p1 v2 p2`<br>`1`: `v1 p1 v2 p2 v3 p3` | — | `0`: arity-2 edge<br>`1`: arity-3 edge | Exact-arity hyperedge in current scope incident to all specified `(v, p)` endpoints. |
| 7 | `0x07` | `PAT_SIG` | `v p` | — | Required signal bit (`0`/`1`) | Port `v:p` exists and its 1-bit mailbox holds `bit`. |

#### Guards (`0x08..0x0F`)

Evaluated only after all referenced registers are bound.

| Dec | Hex | Mnemonic | Operands | `state` Bit | Predicate |
|---:|---:|---|---|---|---|
| 8 | `0x08` | `GRD_EQ` | `v1 v2` | `0`: `v1.id == v2.id`<br>`1`: `v1.state == v2.state` | Equality check (`state=1` requires primitives). |
| 9 | `0x09` | `GRD_NEQ` | `v1 v2` | `0`: `v1.id != v2.id`<br>`1`: `v1.state != v2.state` | Inequality check (`state=1` requires primitives). |
| 10 | `0x0A` | `GRD_FREE` | `v p` | `0`: port free<br>`1`: port occupied | Valid port `v:p` has no incident edge and no interface reservation (inverted if `state=1`). |
| 11 | `0x0B` | `GRD_BIT` | `v` | Required bit (`0`/`1`) | `v` is primitive and `v.state == bit`. |
| 12 | `0x0C` | `GRD_IS_COMP` | `v` | `0`: is composite<br>`1`: is primitive | Vertex kind check. |
| 13 | `0x0D` | `GRD_ENERGY` | — | `0`: $U \ge 16$<br>`1`: $U \ge 64$ | Executing pool active energy threshold. |
| 14 | `0x0E` | `GRD_MATTER` | — | `0`: $M \ge 4$<br>`1`: $M \ge 16$ | Executing pool inactive matter threshold. |
| 15 | `0x0F` | `GRD_ROLE` | `v1 v2` | `0`: `v1.role == v2.role`<br>`1`: `v1.role != v2.role` | Compares primitive role tags (fails if either is composite). |

#### Operations (`0x10..0x23`)

| Dec | Hex | Mnemonic | Operands | `state` Bit | Energy / Matter | Edits | Semantics & Failure Codes |
|---:|---:|---|---|---|---|---:|---|
| 16 | `0x10` | `OP_FLIP` | `v` | Ignored | $1\text{ U}$, $0\text{ M}$ | $1$ | Toggles primitive `v.state`. Fails: `:permission-denied` if composite. |
| 17 | `0x11` | `OP_SETBIT` | `v` | Value (`0`/`1`) | $1\text{ U}$, $0\text{ M}$ | $1$ | Sets primitive `v.state = bit`. Fails: `:permission-denied` if composite. |
| 18 | `0x12` | `OP_SETROLE` | `v` | `0`: $(\text{role}+1) \bmod 64$<br>`1`: copy `V1.role` | $1\text{ U}$, $0\text{ M}$ | $1$ | Updates primitive `v.role`. Fails: `:permission-denied` if composite (or `V1` composite when `state=1`). |
| 19 | `0x13` | `OP_NEWATOM` | — | Initial bit (`0`/`1`) | $2\text{ U}$, $+1\text{ M}$ | $1$ | Allocates `DATA` primitive in current scope (at anchor patch if root); binds to next `Vk`. Fails: `:no-matter`, `:scope-cap`. |
| 20 | `0x14` | `OP_DELATOM` | `v` | Ignored | $1\text{ U}$, $-1\text{ M}$ | $1$ | Destroys primitive `v` if zero incident edges and zero interface reservations. Fails: `:blocked-port`, `:permission-denied`. |
| 21 | `0x15` | `OP_ADDEDGE` | `0`: `v1 p1 v2 p2`<br>`1`: `v1 p1 v2 p2 v3 p3` | `0`: arity-2<br>`1`: arity-3 | $(1+\text{arity})\text{ U}$, $+1\text{ M}$ | $1$ | Creates hyperedge in current scope; payer = executing pool. Distinct vertices, free ports, radius $\le 1$ at root. Fails: `:blocked-port`, `:permission-denied`. |
| 22 | `0x16` | `OP_DELEDGE` | `v p` | Ignored | $1\text{ U}$, $-1\text{ M}$ | $1$ | Deletes edge incident to `v:p`; recycles $1\text{ M}$ to recorded payer pool. Fails: `:no-match`. |
| 23 | `0x17` | `OP_SEND` | `v p` | Payload bit (`0`/`1`) | $1\text{ U} \times \text{recipients}$, $0\text{ M}$ | $1$ | Writes `bit` to mailbox of other endpoints on edge at `v:p`, or across permitted binding. Fails: `:blocked-port`, `:no-match`. |
| 24 | `0x18` | `OP_RECV` | `v p` | `0`: consume only<br>`1`: copy to `v.state` | $1\text{ U}$, $0\text{ M}$ | $1$ | Clears `v:p` mailbox; if `state=1` and primitive, sets `v.state`. Fails: `:no-match`. |
| 25 | `0x19` | `OP_XFER_U` | `v p` | `0`: $8\text{ U}$<br>`1`: $32\text{ U}$ | $1\text{ U}$ fee $+$ payload | $1$ | Transfers active $U$ from executing pool: (a) into composite `v` if `v:p` is `:in`/`:both`; (b) to `v`'s adjacent root patch if `v:p` connected; (c) outward to parent pool if `v:p` reserved by current shell's `:out`/`:both` binding. Fails: `:no-energy`, `:permission-denied`. |
| 26 | `0x1A` | `OP_XFER_M` | `v p` | `0`: $2\text{ M}$<br>`1`: $8\text{ M}$ | $1\text{ U}$ fee, $0$ net $M$ | $1$ | Same routing/permission rules as `OP_XFER_U`, transferring inactive matter $M$. Fails: `:no-matter`, `:permission-denied`. |
| 27 | `0x1B` | `OP_ENCAP2` | `v1 v2 p` | `0`: endow $16\text{ U}, 4\text{ M}$<br>`1`: endow $32\text{ U}, 8\text{ M}$ | $7\text{ U}$ $+$ endowment, $+2\text{ M}$ | $4$ | Wraps distinct `v1, v2` ($\neq V_0$, same patch if root) into new composite bound to next `Vk`. Exposes `v1:p` as `Vk:P0` (`:both`), redirecting any crossing edge or parent interface binding on `v1:p` to `Vk:P0`, and migrating `v1`-`v2` edges inside. Rejects if any other crossing edge/binding exists. Fails: `:blocked-port`, `:no-matter`, `:no-energy`, `:scope-cap`. |
| 28 | `0x1C` | `OP_RELEASE` | `v` | `0`: preserve edges<br>`1`: delete exterior edges | $(4 + c + b)\text{ U}$, recycles shell+bindings $M$ | $1+c+b$ | Releases composite `v` ($\neq V_0$, $c$ children, $b$ bindings) into current scope, transferring pools and children. If `state=0`, reconnects exterior edges through bound inner ports; if `state=1`, deletes exterior edges first. Fails: `:blocked-port`, `:scope-cap`, `:permission-denied`. |
| 29 | `0x1D` | `OP_BIND` | `pOut vIn pIn` | `0`: `:both`<br>`1`: `:in` if `vIn.state=0`, `:out` if `1` | $2\text{ U}$, $+1\text{ M}$ | $1$ | Inside a composite scope, binds owning shell's free outer slot `pOut` (`0..7`) to free local port `vIn:pIn`. Fails: `:permission-denied` (root), `:blocked-port`. |
| 30 | `0x1E` | `OP_UNBIND` | `pOut` | Ignored | $1\text{ U}$, $-1\text{ M}$ | $1$ | Inside a composite scope, removes owning shell's binding on `pOut`. Fails: `:permission-denied` (root), `:blocked-port` (exterior edge attached), `:no-match`. |
| 31 | `0x1F` | `OP_EDIT_DATA` | `vDst vSel vPay` | `0`: protect `ROOT`<br>`1`: allow editing `ROOT` | $2\text{ U}$ (sub/flip/del) or $4\text{ U}$ (ins); $0/+2/-2\text{ M}$ | $1$–$3$ | Requires writable `:code` (`P1`) on `vDst`. Mode $= \text{degree}(\text{vSel}) \bmod 4$ (`0`=substitute role, `1`=flip bit, `2`=insert `vPay` token after cursor, `3`=delete at cursor). Cursor $= \text{vSel.role} \bmod \text{len}(\text{vDst})$ (clamped $\ge 1$ if `state=0` or deleting). Draws/recycles $2\text{ M}$ (atom+edge) with executing pool; invalidates `vDst` cache. Fails: `:permission-denied`, `:no-matter`, `:scope-cap`. |
| 32 | `0x20` | `OP_COPY_SLICE` | `vSrc vDst vSel` | `0`: slice len $1$–$2$<br>`1`: slice len $1$–$4$ | $(2 + 2k)\text{ U}$, $+2k\text{ M}$ | $1 + 2k$ | Requires readable `vSrc` and writable `vDst` (`:code`). Copies $k = 1 + (\text{degree}(\text{vSel}) \bmod (2 \text{ or } 4))$ contiguous tokens from `vSrc` starting at $\text{vSel.role} \bmod \text{len}(\text{vSrc})$ (skipping `ROOT` if $\text{len} > 1$) and splices them after $\text{vSel.role} \bmod \text{len}(\text{vDst})$ in `vDst`. Fails: `:permission-denied`, `:no-matter`, `:scope-cap` (if new $\text{len} > 64$). |
| 33 | `0x21` | `OP_CALL` | `vCallee vArg` | `0`: ignore `ret-bit`<br>`1`: require `ret-bit = 1` | $1\text{ U}$ $+$ callee costs | $1 + \text{callee}$ | Synchronously executes `vCallee` in current scope/tx with `V0 = vCallee`, `V1 = vArg`, shared budgets. Rejects active recursion cycles (`:vm-budget`). If `state=1` and callee finishes with `ret-bit = 0`, fails `:no-match`. |
| 34 | `0x22` | `OP_RET` | — | Return bit (`0`/`1`) | $0\text{ U}$, $0\text{ M}$ | $0$ | Sets current frame `ret-bit = bit` and terminates current frame cleanly. |
| 35 | `0x23` | `OP_MOVE` | `v` | Low direction bit | $2\text{ U}$, $0\text{ M}$ | $1$ | Root scope only. Moves `v` ($\neq V_0$) one patch in cardinal direction $(\text{v.state} \times 2) + \text{flag}$ (`0=N, 1=E, 2=S, 3=W`). Fails: `:permission-denied`, `:blocked-port` (if any incident edge exceeds radius 1). |

#### Operands and neutral padding (`0x24..0x3F`)

| Dec | Hex | Mnemonic | Meaning |
|---:|---:|---|---|
| 36–43 | `0x24..0x2B` | `V0` .. `V7` | Register index $r = \text{role} - 36$ (`0..7`). `state` bit ignored. |
| 44–51 | `0x2C..0x33` | `P0` .. `P7` | Port slot index $s = \text{role} - 44$ (`0..7`). `state` bit ignored. |
| 52–63 | `0x34..0x3F` | `NOP` | Inert padding token. Rejected in strict mode; skipped in forgiving mode. |

### 6.4 Human-facing S-expression notation & strict vs. forgiving decoders

Human-readable configs and fixtures may express ribbons as S-expressions compiled by the project codec into raw token bytes—never evaluated with host `eval`. Use `*read-eval*` bound to `NIL` for trusted configs and validate all schemas; never intern generated symbols at runtime.

To prevent lethal mutational cliffs while testing the role of syntactic strictness explicitly in E02, implement two deterministic decoding modes:

- **Strict mode (`:strict`):** Valid iff: (1) `C:P0` binds `ROOT:P0` and no other atom in `C` has `role = 1`; (2) every atom in `C` lies on the single `P1 -> P0` ribbon (no cycles, no non-binary links, $\text{len} \le 64$); (3) no `DATA` or `NOP` tokens appear; (4) strict section order `ROOT -> PAT* -> GRD* -> OP+`; (5) exact operand count and type (`V` vs. `P`); (6) every register operand satisfies $r < \text{bound\_regs} \le 8$; (7) unless `ROOT[1]` is set, `patterns` contains $\ge 1$ pattern token.
- **Forgiving mode (`:forgiving`):**
  1. Walk `P1 -> P0` from `ROOT` until hitting a free `P1`, malformed link, repeated vertex, or length $64$; ignore disconnected atoms.
  2. Skip `DATA`, extra `ROOT`, `NOP`, and stray operand tokens where an opcode is expected.
  3. Partition interleaved `PAT`, `GRD`, and `OP` instructions into their three respective lists preserving ribbon order; truncate excess entries at section caps.
  4. Discard truncated trailing instructions; repair required operands deterministically via $r = \text{token-role}(b) \bmod \text{bound\_regs}$ for `V` and $p = \text{token-role}(b) \bmod 4$ (or $\bmod 8$ for `OP_BIND`/`OP_UNBIND` outer slots) for `P`.
  5. Valid whenever `ROOT` is valid and the final `ops` list has length $\ge 1$.

**Bytecode IR & canonical signature:** Validated sections compile into flat `(simple-array u8 (*))` arrays with decoded `0..7` operands; the interpreter dispatches via `(ecase op ...)` over `(integer 16 35)` with zero allocation. Canonical rule signatures hash the normalized `(root-flag, canonical-patterns, sorted-guards, ops)` bytes with FNV-1a-64 (`fnv1a-64-bytes`), retaining raw ribbon bytes in `rule-cache` for exact collision checks.

**Deterministic failure precedence:** Always check runtime conditions in exact order:
1. Budgets (`:vm-budget`, `:match-budget`)
2. Liveness (`:stale-handle`, `:invalid-carrier`)
3. Permission & locality (`:permission-denied`)
4. Structural preconditions (`:blocked-port`, `:no-match`)
5. Capacity & resources (`:scope-cap` $\to$ `:no-matter` $\to$ `:no-energy`)

### 6.5 Bootstrap and concrete B1 seed catalog

Random graphs do not necessarily contain valid program encodings. Implement three initialization conditions:

| Condition | What is initially supplied | What it tests |
|---|---|---|
| **B0** random only | Random ordinary atoms/edges and role bits; no valid rule seed | Spontaneous syntax probability under perturbation (expected freeze at zero perturbation) |
| **B1** minimal seeds | Concrete 9-rule catalog below placed in 16 of the 64 source patches; all seeds mutable/destructible | Main discovery experiment |
| **B2** positive fixture | Handcrafted rule-generating/maintaining modules and nested functional units | Confirms engine/observer sensitivity; never evidence of emergence |

All 9 B1 seeds strictly follow `ROOT -> PAT* -> GRD* -> OP+` order so they are 100% valid under **both** `:strict` and `:forgiving` decoders. `OP_EDIT_DATA` and `OP_COPY_SLICE` are purely deterministic and data-driven (steered by local atom degrees, roles, and states—zero hidden RNG inside rules), and `S9-RETAG` lets ordinary atoms become `ROOT` tokens to be encapsulated into new carriers.

| Seed | Function | Exact Ribbon Tokens | Atoms | Edges | Matter* | Upkeep / Cycle† |
|---|---|---|---:|---:|---:|---:|
| **`S1-FLIP`** | Flip `?anchor` bit if bonded to a `state=1` neighbor on `P0` | `ROOT` `PAT_V[1]` `PAT_E` `V1` `P0` `V2` `P0` `OP_FLIP` `V1` | $9$ | $8$ | $20$ | $12\text{ U}$ |
| **`S2-BOND`** | Connect `?anchor` and a free local atom on `P0` | `ROOT` `PAT_V_ANY` `GRD_FREE` `V1` `P0` `GRD_FREE` `V2` `P0` `OP_ADDEDGE` `V1` `P0` `V2` `P0` | $13$ | $12$ | $28$ | $16\text{ U}$ |
| **`S3-BREAK`** | Delete `P0` edge if `?anchor` has `state=1` | `ROOT` `PAT_V_ANY` `PAT_E` `V1` `P0` `V2` `P0` `GRD_BIT[1]` `V1` `OP_DELEDGE` `V1` `P0` | $12$ | $11$ | $26$ | $15\text{ U}$ |
| **`S4-XFER`** | Push $8\text{ U}$ into bonded composite `V2` via `V2:P0` when `V1.state=1` | `ROOT` `PAT_COMP` `PAT_E` `V1` `P0` `V2` `P0` `GRD_BIT[1]` `V1` `OP_XFER_U` `V2` `P0` | $12$ | $11$ | $26$ | $15\text{ U}$ |
| **`S5-ENCAP`** | Wrap bonded `V1,V2` into shell, expose `V1:P1` on `P0`, endow pool | `ROOT` `PAT_V_ANY` `PAT_E` `V1` `P0` `V2` `P0` `OP_ENCAP2` `V1` `V2` `P1` | $11$ | $10$ | $24$ | $14\text{ U}$ |
| **`S6-RELEASE`** | Release composite `?anchor` on receiving signal bit `1` on `P0` | `ROOT` `PAT_SIG[1]` `V1` `P0` `GRD_IS_COMP` `V1` `OP_RELEASE` `V1` | $8$ | $7$ | $18$ | $11\text{ U}$ |
| **`S7-MUTATE`** | Data-driven `OP_EDIT_DATA` on `V2` using `V1` (selector) & `V3` (payload) | `ROOT` `PAT_CARRIER[1]` `PAT_V_ANY` `OP_EDIT_DATA` `V2` `V1` `V3` | $7$ | $6$ | $16$ | $10\text{ U}$ |
| **`S8-SPLICE`** | Copy 1–2 token slice from readable `V2` into writable `V3` via `V1` | `ROOT` `PAT_CARRIER[0]` `PAT_CARRIER[1]` `OP_COPY_SLICE` `V2` `V3` `V1` | $7$ | $6$ | $16$ | $10\text{ U}$ |
| **`S9-RETAG`** | Advance ordinary atom `V1`'s role tag when bonded to `state=1` neighbor | `ROOT` `PAT_V[1]` `PAT_E` `V1` `P0` `V2` `P0` `OP_SETROLE` `V1` | $9$ | $8$ | $20$ | $12\text{ U}$ |
| **Total (1 patch)** | **9 carriers** | — | **$88$** | **$79$** | **$194$** | **$115\text{ U}$** |
| **Total (16 patches)** | **144 carriers** | — | **$1,408$** | **$1,264$** | **$3,104$** | **$1,840\text{ U}$** |

*\*Total Matter = atoms + edges + 1 shell + 2 interface bindings.*\
*†Upkeep / Cycle = $(\text{edges} \times 1) + (\text{shell} \times 2) + (\text{bindings} \times 1)$.*

Reference raw ribbon hex encodings (checked into `tests/fixtures/`):

```text
S2-BOND:   01 03 0A 25 2C 0A 26 2C 15 25 2C 26 2C
S4-XFER:   01 04 06 25 2C 26 2C 4B 25 19 26 2C
S7-MUTATE: 01 45 03 1F 26 25 27
S8-SPLICE: 01 05 45 20 26 27 25
```

Seed rule carriers are physical composites; distinguish **syntax containment** from subsequently generated functional hierarchy in all metrics. An optional **exogenous local perturbation** mechanism flips a bit/role, modifies a local connection, or applies a bounded paid syntax edit with configurable rate (default $1/64$ per proposal; sweep $0$, $1/1024$, $1/64$, $1/16$, plus a switch-off-at-epoch-100 arm). In B0, an optional grammar-fragment nucleation arm is explicitly labeled `B0-G`.

### 6.6 Endogenous rule generation

All endogenous variation emerges from local paid sequences of `OP_EDIT_DATA`, `OP_COPY_SLICE`, `OP_SETROLE`, and `OP_ENCAP2`:
- **Mutation:** substitute role, flip state bit, insert/delete token (`OP_EDIT_DATA`).
- **Recombination:** splice 1–4 token slices between neighboring carriers (`OP_COPY_SLICE`).
- **Specialization / Generalization:** insert/delete guard or constraint tokens.
- **Composition:** construct a carrier invoking two local carriers via `OP_CALL` or physically splicing their operations.
- **Reflection:** generate a carrier whose operations edit carriers that themselves perform generation.

No host novelty detector proposes macros or repairs broken carriers. Retention follows continued physical existence and execution.

---

## 7. Matching, scheduling, and atomic execution

### 7.1 Local candidate discovery and active-scope scheduling

Sampling anchors uniformly over *all* live vertices including interior syntax atoms causes passive rule carriers to steal scheduler ticks (yielding `:no-carrier` whenever a carrier has no internal writer rule), artificially slowing chemistry as rule populations grow.

To eliminate syntax-mass scheduler dilution while remaining 100% deterministic:
- Maintain the dense `world-active-anchors` vector (Section 4.2) containing only live vertices belonging to **active scopes**—composite scopes containing at least one live `:exec` carrier, plus root patches whose radius-1 contact neighborhood contains at least one `:exec` carrier.
- Maintain $O(1)$ deterministic swap-remove via `vertex-anchor-pos` whenever scopes/patches gain or lose their last `:exec` carrier.
- Log `active_anchor_count` alongside `total_vertex_count` in `performance.csv` and `outcomes.csv` so effective attempt rates are completely auditable.

Once an anchor is sampled uniformly via `rng-below`, identify its scope and paying pool. Root anchors contact candidates within radius-1 patches; interior anchors contact vertices within 2 incidence hops plus up to 8 sampled local contact candidates when enabled. Select one eligible local `:exec` carrier uniformly from a stable sorted list. Ancestor depth never grants extra scheduler ticks; a composite shell is one exterior anchor.

### 7.2 Matcher

Use anchored backtracking over the local accessible candidate set:
1. Pre-bind `V0 = ?self` and `V1 = ?anchor`.
2. Order pattern binders from most constrained (`PAT_CARRIER`, `PAT_COMP`, `PAT_V`) to least constrained (`PAT_V_ANY`), breaking ties by ribbon ordinal.
3. Enforce injectivity, exact edge arity (`PAT_E`), and mailbox checks (`PAT_SIG`) incrementally.
4. Evaluate guards (`GRD_*`) as soon as their operands are bound. Collect up to $8$ valid matches within the $256$-check fuel cap; choose one uniformly via `rng-below`. Measure search-order sensitivity in later sweeps.
5. Distinguish `:no-match` from `:match-budget`.

Compare the production matcher against an exhaustive small-graph reference matcher on fixtures. The production matcher may return an incomplete set under fuel caps, never an invalid match.

### 7.3 Event order and simulation clock

Use an integer attempt clock, integer fast-epoch counter (every $4,096$ attempts), and integer upkeep-epoch counter (every $16,384$ attempts = $4$ fast epochs). Never use wall-clock time in physical decisions.

```lisp
(defun step-world (world)
  (let* ((attempt (incf (world-attempt-clock world)))
         (perturb-p (perturbation-due-p world))
         (anchor (if perturb-p (sample-live-physical-anchor world)
                     (sample-active-anchor world)))
         (result (cond
                   ((null anchor) :empty-active-world)
                   (perturb-p (attempt-perturbation world anchor))
                   (t (attempt-local-reaction world anchor)))))
    (record-attempt world attempt result)
    (when (zerop (mod attempt (cfg-fast-epoch-attempts world)))
      (incf (world-fast-epoch world))
      (run-fast-resource-epoch world) ; root W diffusion -> sources -> composite seepage
      (when (zerop (mod (world-fast-epoch world) (cfg-upkeep-every-fast-epochs world)))
        (incf (world-upkeep-epoch world))
        (run-upkeep-and-dissolution world)))
    result))
```

For a perturbation, sample uniformly among live vertices including inert regions. Register the local paid moves and probabilities separately for B0 and B0-G. Test a carrier-free world with perturbation off and again with a scheduled affordable perturbation. Record proposals, eligibility and commits. B0-G must specify the matter source and exact physical fragment deposited.

A selected eligible reaction charges the $1\text{ U}$ base attempt fee before matching if affordable; that payment persists even if matching or execution fails. Unaffordable attempts record `:no-energy` and perform no matching. Perturbations pay equivalent base/edit costs. Matcher and VM work units are tracked independently of physical energy.

### 7.4 Transaction semantics and failure taxonomy

Plan each event into `world-scratch-tx` (Section 4.3). Newly staged edits are visible to subsequent operations in the same transaction. Reserve matter and energy eagerly as operations stage—never permit temporary negative balances even if a later operation would refund them. Validate local graph invariants, permissions, containment acyclicity, and versions before commit.

Commit applies the staged plan atomically, allocates permanent IDs deterministically, updates `ledger` and `active-anchors`, invalidates affected `rule-cache` entries, and emits a causal record. Failed plans reset `scratch-tx` with zero structural mutation; only base attempt fee, PRNG advancement, clock, and outcome counters persist.

Enumerated outcomes: `:commit-ok`, `:empty-active-world`, `:no-carrier`, `:no-match`, `:no-energy`, `:no-matter`, `:blocked-port`, `:permission-denied`, `:invalid-carrier`, `:stale-handle`, `:match-budget`, `:vm-budget`, `:scope-cap`, `:conflict`. Invariant violations are fatal host errors that dump a diagnostic checkpoint and exit nonzero.

---

## 8. Encapsulation and recursive organization

### 8.1 `OP_ENCAP2` and mandatory parent-binding redirection (M4)

`OP_ENCAP2 v1 v2 p` wraps two distinct direct children $v_1, v_2 \neq V_0$ in the executing scope (same patch if root) into a new composite shell bound to the next register `Vk`, paying $7\text{ U}$ construction cost plus the chosen endowment ($16\text{ U}, 4\text{ M}$ or $32\text{ U}, 8\text{ M}$) and $2\text{ M}$ for the shell and binding.

Classify every incident edge and interface binding:
- **Fully internal (`v1`–`v2`):** Migrate into the child scope intact; transfer upkeep payer to the new child scope.
- **Fully external:** Leave unchanged.
- **Allowed crossing on `v1:p`:** Expose `v1:p` as `Vk:P0` (`:both`). If `v1:p` carries an exterior crossing edge, redirect that edge endpoint to `Vk:P0`.
- **Mandatory parent-binding redirection (M4):** If the enclosing parent composite already has an interface binding $B$ targeting `v1:p`, atomically redirect $B$'s interior target to `Vk:P0` and bind `Vk:P0 -> v1:p`, transferring reservation cleanly without duplicating bindings. Because E06 requires building a second organizational level inside an existing functional unit, this case is required in M4 and verified by fixture **`F06b`**.
- **Any other crossing edge or binding:** Reject atomically with `:blocked-port`.

Use iterative ancestor traversal to enforce acyclicity without risking host stack overflow.

### 8.2 Release, fusion, and fission

`OP_RELEASE v` removes composite shell $v \neq V_0$, moves its direct children and internal edges into the parent scope (or former shell's patch at root), transfers remaining interior pools, recycles shell and binding matter, and either reconnects exterior edges via bound inner ports (`state=0`) or deletes exterior edges first (`state=1`). With no intervening edits, an encapsulate/release round trip restores exact logical topology.

Fusion, fission, and reproduction are not privileged substrate primitives; they arise from sequences of `OP_RELEASE`, graph edits, `OP_ENCAP2`, and paid `OP_COPY_SLICE` / `OP_NEWATOM` operations.

### 8.3 Worked example

Suppose $A$ and $B$ are bonded internally, and $B:P1$ has an exterior edge to $C$. A rule executes `OP_ENCAP2 B A P1`, creating composite $X$. The $A$–$B$ edge migrates into $X$'s child scope, the $B$–$C$ edge now connects $X:P0$ to $C$, and $X$'s binding connects $X:P0$ to $B:P1$. If $X$ is later wrapped alongside $Y$ inside $Z$ (with $X:P0$ exposed as $Z:P0$), both $X$ and $Y$ remain dynamic, and signals entering $Z:P0$ cross one hop per action into $X:P0$ and then into $B:P1$. Decorative nesting without coordinated capability is explicitly flagged by the observer.

---

## 9. Endogenous abstraction and higher-order rules

### 9.1 Physical callable modules (`OP_CALL` / `OP_RET`)

A carrier exposing `:exec` (`P0`) may be invoked synchronously within the same scope and transaction via `OP_CALL vCallee vArg`. The callee executes with `V0 = vCallee`, `V1 = vArg`, sharing the caller's remaining match fuel, VM instructions, edit budget, and 8-frame call stack. Active recursion cycles are detected via `tx-overlay-active-carriers` and rejected with `:vm-budget`. `OP_RET` sets the frame's 1-bit `ret-bit` and returns; `OP_CALL[1]` requires `ret-bit = 1` or fails with `:no-match`, enabling guarded modular composition.

Calls resolve against the physical carrier at execution time, not a global host function table. Deleting or editing a callee immediately changes future invocations. Self-modification during a transaction executes against a snapshot of the running bytecode while subsequent calls see the overlay version.

### 9.2 Compose before optimizing; bytecode cache discipline

A generator builds higher-order behavior either by constructing a carrier that invokes $F$ and $G$ via `OP_CALL`, or by splicing their ribbons via `OP_COPY_SLICE`. Both pay full matter, upkeep, and execution costs.

`rule-cache` compiles decoded ribbons into flat `(simple-array u8 (*))` bytecode vectors. Cache keys include physical `encoding-version`, ISA version, and `decoder-mode`. Every syntax edit invalidates the target carrier's cache immediately. Cache eviction or misses never alter logical trajectories, work counters, or physical costs. Never fuse multi-event asynchronous processes into a single atomic macro; distinguish **endogenous semantic abstraction** from **host bytecode optimization**.

---

## 10. Causal history and lineage

Maintain a read-only provenance layer separate from physical state. Each committed event logs ID, attempt, fast/upkeep epoch, carrier ID and encoding version, scope, bounded read dependencies, effects, matter/energy deltas, and origin (`seed`, `endogenous`, `perturbation`, `maintenance`, `source`, `probe`). Track last-writer event per record (and field-level for rigorous intervention tests). Label aggregate pool resource dependencies as coarse rather than falsely exact.

Store the event dependency DAG as an append-only stream separating **structural ancestry** (`copied-from`, `edited-from`, `encapsulated-into`) from **causal ancestry** (which prior event produced state actually read). Retain full traces for short runs and windowed traces plus cumulative innovation counters for long runs, explicitly reporting retention coverage.

### 10.1 Innovation attribution

For each new canonical rule signature, record first appearance, immediate generating event (`endogenous`, `exogenous`, `mixed`), ancestor versions, first successful commit, usage count, downstream composition (`OP_CALL` or `OP_COPY_SLICE` reuse), last seen epoch, and probe status. Report both immediate generating origin and ancestral dependence over a declared horizon so perturbed lineages are not permanently misclassified as exogenous.

---

## 11. Reproducibility and persistence

### 11.1 RNG and stable ordering

Use the unboxed SplitMix64 PRNG from Section 4.1 with explicit domain-separated streams (`init`, `sim`, `probe`) derived from the manifest seed. Store full 64-bit PRNG state in checkpoints. Never let Lisp hash table iteration order or `sxhash` enter simulation or canonical state hashing.

### 11.2 Checkpoints (minimal in M2, hardened in M6)

Serialize live entities, generations, ports, scopes, patches, pools, active-anchor list, clocks/epochs, maintenance queue, PRNG state, rule encoding versions, and lineage counters at quiescent epoch boundaries. Start with validated canonical S-expressions (with `*read-eval*` bound to `NIL` and strict schema/bound checks); migrate to a little-endian binary format only if profiling warrants it. Write to a temporary file, checksum with FNV-1a-64, and atomically rename, keeping the last two complete checkpoints. Rebuilt caches and indexes are excluded from logical state hashes. Test exact checkpoint/resume bit-for-bit replay against uninterrupted runs (`F14`).

### 11.3 Development workflow and CLI

Compile with ASDF/SBCL; never live-patch host physics during recorded runs. Proposed zero-dependency CLI interface (`scripts/rhg.lisp` parsing `sb-ext:*posix-argv*` and exiting nonzero on any failure):

```sh
sbcl --version
sbcl --noinform --script scripts/rhg.lisp test
sbcl --noinform --script scripts/rhg.lisp validate configs/E04.sexp
sbcl --noinform --script scripts/rhg.lisp run --config configs/E04.sexp --seed 101
sbcl --noinform --script scripts/rhg.lisp resume --checkpoint runs/EXAMPLE/checkpoints/latest.sexp
sbcl --noinform --script scripts/rhg.lisp report --run runs/EXAMPLE
```

---

## 12. Independent complexity evaluator

The observer consumes immutable snapshots and interval summaries, never mutating the live world or returning feedback to the scheduler. Keep `rhg/observer` decoupled via read-only snapshot structs; defer implementing multi-substrate generic CLOS adapters until RHG produces validated behaviors worth comparing against cellular automata.

### 12.1 Two-stage budgeted observer

Running full 5-condition $\times$ 8-replicate $\times$ 4,096-attempt counterfactual probes every 25 fast epochs can consume $10\text{M}$–$30\text{M}+$ attempts per checkpoint ($>100\times$ the production simulation budget). Replace the single cadence with a two-stage budget:

1. **Stage 1 — Lightweight Telemetry (every 25 fast epochs):** Structural metrics, matter/energy ledgers, active-anchor ratio, rule signature diversity, boundary traffic, and regime diagnostics (zero world cloning).
2. **Stage 2 — Counterfactual Probes (every 250–500 fast epochs, or logarithmically spaced):**
   - Apply a pre-registered fast activity filter selecting candidates with $\ge 1$ boundary event or internal commit in the preceding window, **plus** a fixed unbiased random sample of inactive shells as a negative calibration control.
   - Cap total cumulative probe work per run to $\le 25\%$ of production work, logged independently in `probes.csv`.

### 12.2 Structural metrics (diagnostic, not success criteria)

| Metric | Definition / implementation | Failure it exposes |
|---|---|---|
| Active/inactive mass | Ledger counts by object class, patch, and scope | Hidden growth, depletion |
| Depth distribution | Median, p90, max depth, mass-weighted depth; separate syntax-only carriers | Wrapper treadmill |
| Effective branching | Direct non-syntax child distribution and fraction of unary shells | Vacuous nesting |
| Connectivity | Largest component fraction, mean degree, occupied ports, arity distribution | Blob or fragmentation |
| Boundary selectivity | Exposed ports / internal eligible ports, actual signal & transfer traffic | Decorative or impermeable shells |
| Rule diversity | Canonical FNV-1a-64 signatures, entropy, valid/inert split, strict vs. forgiving yield | Monoculture or syntax churn |
| Structural diversity | Local incidence motifs and canonicalized small graph signatures | Homogenization |
| Repetition/compression | Fixed serialized structural encoding and fixed compressor/DL estimator | Large repeated patterns |

### 12.3 Dual counterfactual probe protocol (isolated + in-situ)

Probing extracted composites solely with external bit-pulse trains misses genuine **catalytic, metabolic, or transport** capabilities that operate on graphs or energy flows rather than bit pulses. v0.2 therefore runs two co-equal primary probe modes on snapshot clones under paired PRNG streams:

1. **Isolated stimulus-response probes:** Extract the candidate composite with its internal pools and interface stubs into a standardized probe arena. Apply baseline no-stimulus plus a fixed ensemble of bit pulses, timing schedules, and energy-sink attachments (up to $4,096$ attempts). Measure I/O response tables, timing histograms, sink throughput, and recovery after perturbation.
2. **In-situ counterfactual knockouts:** Clone the full world snapshot, apply the intervention directly to the candidate *in its native patch/neighborhood*, simulate intact vs. intervened clones for $K$ fast epochs (e.g., $K = 4$) under paired PRNG streams, and measure paired $\Delta Q$ on local patch energy throughput, neighboring structural persistence, and downstream reaction diversity.

For every probed candidate, evaluate paired replicas across five conditions:
- **Intact:** original structure and resource allocation.
- **Shuffled:** scramble internal edges/states/bindings preserving matter, port degrees, and pools.
- **Partitioned:** disable communication across an internal partition while retaining components and budgets.
- **Rule-ablated:** disable the candidate's relevant carrier(s) vs. size-matched random ablation.
- **Flattened:** remove the shell in a clone preserving internal topology and exposed access where possible.

### 12.4 Functional depth, cumulative innovation, and regime labels

A **validated functional unit** exhibits: (i) repeatable response or in-situ causal impact under probes; (ii) persistence over a predeclared horizon; and (iii) replicated paired effect $\Delta Q = Q_{\text{intact}} - Q_{\text{control}}$ exceeding fixture-calibrated repeatability noise. A **validated transition** occurs only when a parent exhibits a repeatable capability not reproduced by its isolated children or their uncoordinated union under matched inputs and resources, dependent on cross-child coordination. **Effective functional depth** is the longest ancestor chain of validated transitions with distinct capabilities at each step (reported as a sampled lower bound, separate from physical and syntax depth).

Track cumulative innovation independently: new canonical rule signatures per work unit, new repeatable behavioral classes per work unit, retention at $5, 20, 100$ upkeep epochs (right-censored), dynamic `OP_CALL` / dependency depth, longest verified innovation chain, and immediate `endogenous`/`exogenous`/`mixed` origin.

Assign descriptive, non-feedback regime tags using fixture-calibrated thresholds published before T3 confirmation: `Frozen`, `Blob candidate`, `Fragmented isolation`, `Growth treadmill`, `Syntax churn`, `Stable ecology`, `Generative candidate`, and `Repeated-transition candidate`. Never use regime labels to feed back into physics or as confirmatory stopping rules.

---

## 13. Experiment runner, controls, and statistical protocol

### 13.1 Manifests and configuration (`:schema 2`)

Every run is fully specified by an immutable S-expression manifest with no environment-dependent defaults:

```lisp
(:schema 2 :experiment "E04" :seed 101
 :initialization :b1 :atoms 4096 :matter 16384 :tokens 131072
 :patch-grid (16 16) :source-count 64 :source-rate 64
 :fast-epoch-attempts 4096 :upkeep-every-fast-epochs 4
 :max-attempts 1048576 :max-work 100000000
 :decoder-mode :forgiving
 :features (:editable-rules t :copy-slice t :encapsulation t :release t
            :calls nil :root-move t :passive-diffusion nil
            :passive-seepage t :perturbation-rate (1 64)
            :edge-upkeep t :shell-upkeep t :selective-ports t)
 :observer (:stage1-fast-epochs 25 :stage2-fast-epochs 250
            :candidates-per-stratum 4 :inactive-control-sample 2
            :probe-max-attempts 4096 :in-situ-fast-epochs 4
            :replicates 8 :max-probe-work-fraction 0.25)
 :checkpoint-every-fast-epochs 100 :trace-mode :windowed)
```

Work units count deterministic elementary operations (candidate checks, VM instructions, primitive edits, cleanup steps, scheduler ticks) independently of wall time and physical energy. Match arms on total inventory, source throughput, and attempt/work budgets; substitute equivalent inactive matter when a control omits seeded carriers.

### 13.1a Proposed admission and inference rules

**Initializer.** Specify integer class counts, initial U/W/M per pool, edge payer and binding permissions for every tier. Verify totals independently. Sixteen B1 placements require 1,408 syntax atoms and 3,104 matter before the ordinary graph exists. State whether tier size means ordinary atoms or total inventory. Give the small smoke tier its own feasible catalog and grid, or run the full initializer. Report realized source recycling and burn beside their assumed or maximum values.

**First scientific comparison (E02).** From paired B1 initial states, compare editable and syntax-frozen worlds over a fixed attempt horizon. In the frozen arm audit all paths to changing executable syntax, including perturbations, retagging and rewiring. Both arms can acquire new collective behaviors. Use the same primary endpoint in both: the per-world count of distinct behavioral classes absent from the authored baseline on registered inputs, reproduced on fresh probe seeds, and still expressed 20 upkeep epochs after first detection. Register the readouts, equivalence tolerance, smallest meaningful paired difference, test, interval and holdout panel before confirmation. For a claim of rule invention, additionally restore the ancestral ribbon in a clone and compare with an edit-matched sham. Report syntax births, qualifying behaviors and edit-dependent behaviors separately. A longer ribbon alone contributes zero to the behavioral endpoint.

**Mechanism admission.** Require a reproducible sequence of legal paid events leading from the declared B1 initializer to a newly executable carrier before interpreting carrier birth rates. A supplied intermediate tests a mechanism step only. Distinguish making a carrier from editing an existing one. List the enabled seeds and disabled-opcode semantics for each arm. For E03, verify equivalence on tested expanded programs under register, pattern, edit, atomicity and length limits. Report non-expandable cases separately.

**Probe feasibility.** Eight replicas × five conditions × (4,096 isolated + 16,384 in-situ attempts) gives 819,200 probe attempts for one candidate at full horizons, before extra stimuli, shams or child-union controls. T2 has 1,048,576 production attempts. The actual 25% cap uses work units: benchmark each mode, bound work per clone, and reserve complete paired panels before admitting candidates. Fix snapshot times, selection probabilities and random order within strata. Reserve capacity for inactive controls. Report eligible, sampled, fully assayed and indeterminate counts. A run with no affordable full panel contributes telemetry only. Equalize observation opportunity across arms.

**Causal contrast.** For each capability freeze Q, direction, effect threshold, stimulus, horizon, allowed probe modes and required interventions. Preserve local pools, accessible ports, upkeep and scheduler opportunity in sham clones wherever possible. Measure residual changes from each intervention. Paired RNG seeds can produce different proposals after the eligible-anchor set changes. For H6 require two temporally ordered transitions on the same documented lineage. At each transition compare intact parent, children and resource-matched uncoordinated union, and disable the specific coordinating interaction. A terminal snapshot by itself measures depth without dating either transition.

**Denominators.** Preserve all assigned worlds and terminal statuses. A behavior known to disappear before its horizon fails retention. A late birth with insufficient follow-up is administratively censored. A crashed world or an unassayed candidate has an unknown outcome. Report counts and sensitivity bounds when missing observations could change the conclusion. For H5 include mixed and unresolved origin, and report the proportion of worlds with no retained innovation. Freeze the comparison family, stopping rules and holdout seeds before confirmation.

**Scale.** T4 increases attempts with inventory. Add a second time point at the same size and compare sizes at both a shared absolute horizon and matched attempts per initial ordinary atom. Specify how patch count, source density, resources per patch and upkeep intervals change. Report realized work per active anchor and maintenance cycles. This gives a separate time contrast and makes the exposure used for a size contrast explicit.

**Build order.** At M1 use direct transaction fixtures. At M2 add minimal carrier containment and port bindings needed to schedule physical ribbons. At M4 implement dynamic ordinary encapsulation and release. Pre-M7 runs can establish viability and fixture behavior; the causal E02 result requires the validated probe. Use E02 as the first scientific decision point before committing to long hierarchy and scale runs.

### 13.2 Staged experimental matrix

| ID | Enabled mechanisms and variants | Primary endpoint | Required controls |
|---|---|---|---|
| **E00** | Store, ledger, scheduler; no adaptive rules | Invariants, exact replay, expected freeze | No-energy, saturated ports, null world, exhaustive matcher fixtures |
| **E01** | Primitive graph edits, seepage, mobility, fixed seeds | Persistent reaction motifs and sustained activity | B0, no upkeep, static patches vs. `OP_MOVE`, uniform vs. heterogeneous sources |
| **E02** | Mutable ribbons (`OP_EDIT_DATA`, `OP_COPY_SLICE`), no ordinary compartments | Repeatable rule-generated behaviors, origin, retention | Fixed rules; `:strict` vs. `:forgiving` decoder; B0/B0-G/B1 |
| **E03** | Local `OP_CALL`/`OP_RET` composition, no ordinary compartments | Verified multi-operation reuse | Calls disabled with expanded explicit sequence cap; cache disabled |
| **E04** | `OP_ENCAP2`, `OP_RELEASE`, selective ports, parent redirection | Validated functional units beyond syntax containers | Random encapsulation, flat ordinary graph, zero-seepage membrane |
| **E05** | Interface exchange (`OP_XFER_U`/`M`, signals) & heterogeneous sources | Coordinated cross-composite capability (isolated + in-situ) | Uniform sources; matched throughput; shuffled interfaces |
| **E06** | Recursive encapsulation with no fixed depth cap | Validated successive organizational transitions | Single ordinary nesting cap; random nesting; equal-mass flat baseline |
| **E07** | Rule-generating rules and endogenous variation | Retained innovations immediately generated endogenously | Exogenous-only; no reflection; exogenous off at upkeep epoch 100 |
| **E08** | Complete system, longer horizons and larger inventories | Sustained cumulative innovation and scaling | Best matched nulls plus independent holdout seeds |

### 13.3 Core ablations

- **Fixed rules:** disallow syntax edits and new carrier formation; retain equivalent syntax mass.
- **Strict vs. forgiving decoding:** compare `:strict` against `:forgiving` ribbon decoding on matched seeds (`E02`).
- **Zero-seepage membranes:** disable passive composite $U$ seepage and/or $W$ venting to quantify metabolic bootstrap requirements (`E04`).
- **Static patches vs. passive diffusion:** disable `OP_MOVE`, and separately test passive random-walk diffusion of unbonded primitives (`E01`).
- **No reflection / No exogenous mutation:** isolate rule-originated edits vs. host perturbation (`E07`).
- **Flat / Random hierarchy / No dissolution / Boundary permeability / Cheap connections:** isolate anti-blob and hierarchy mechanisms (`E04`–`E06`).

### 13.4 Run schedule and statistical protocol

| Tier | Inventory / world size | Attempts per seed | Seeds per condition | Purpose |
|---|---|---:|---:|---|
| **T0** fixtures | $8$–$128$ primitives | $100$–$10,000$ | deterministic | Correctness and semantics (`F00`–`F23`) |
| **T1** smoke / viability | $256$–$4,096$ primitives | $65,536$–$262,144$ | $4$ | Seed survival, fossil collapse, mutational viability |
| **T2** screening | $4,096$ primitives | $1,048,576$ | $8$ | Fractional-factorial parameter screening |
| **T3** confirmation | $4,096$ primitives | $4,194,304$ | $24$ paired seeds | Primary hypothesis tests with holdout seeds |
| **T4** scale | $4,096$, $16,384$, $65,536$ primitives | $4\text{M}$, $16\text{M}$, $64\text{M}$ nominal | $8$–$12$ per size | Population and time scaling |
| **T5** long horizon | Best viable configurations | $16\text{M}$–$256\text{M}$ (benchmarked) | $\ge 6$ independent | Late-window innovation and plateau analysis |

The independent universe (seed) is the statistical unit. Report medians, IQRs, per-seed trajectories, paired effect sizes, and paired bootstrap confidence intervals across seeds, applying Holm adjustment for preregistered confirmatory test families. Keep statistical analysis reproducible via versioned CSV exports and optional `analysis/` Python/R scripts.

---

## 14. Reports, inspection, and interoperability

Emit one self-contained Markdown report per experiment batch backed by RFC-quoted CSV tables (explicit `NA`, never silent zero substitution) and immutable run manifests:

```text
runs/<experiment>/<manifest-id>/
  manifest.sexp   status.sexp   summary.md
  metrics.csv     outcomes.csv  hierarchy.csv  innovations.csv
  probes.csv      resources.csv rule-signatures.csv  performance.csv
  events/part-000001.sexp  checkpoints/latest.sexp  snapshots/  errors/
runs/<experiment>/batch-report.md
runs/<experiment>/batch-summary.csv
```

Minimum CSV schemas remain identical to v0.1, augmented with `active_anchor_count` in `performance.csv` and `probe_mode` (`:isolated` / `:in-situ`) in `probes.csv`. Provide CLI utilities `trace --entity ID`, `inspect --scope ID` (printing ribbon mnemonics and pools), and bounded Graphviz DOT export for local scope inspection.

---

## 15. SBCL performance and parallel scaling

### 15.1 Hot-path discipline

- Profile before optimizing (`time`, `sb-sprof`, allocation bytes, GC seconds). Never apply global `(safety 0)`.
- Keep hot fields unboxed: typed `(unsigned-byte 64)` PRNG slots, `u32` IDs/balances (unboxed fixnums on 64-bit SBCL), flat `ports` arrays, preallocated `world-scratch-tx`, and flat `(simple-array u8 (*))` bytecode vectors.
- Never construct S-expressions or cons cells in the match/execute/commit loop. Verify zero consing on core hot paths in unit benchmarks.
- Bound host memory explicitly via fixed matter, windowed traces, and cache eviction; stop cleanly with a diagnostic if a host memory ceiling is hit.

### 15.2 Apple Silicon parallelism strategy

1. **OS worker processes for independent ensembles (primary):** Because SBCL threads share a single stop-the-world GC, execute independent seeds as separate OS processes (via `sb-ext:run-program` or a coordinator script). Benchmark $1, 2, 4, 6, 8$ workers against Apple Silicon performance cores and memory pressure. OS processes give linear throughput scaling and clean fault isolation.
2. **Process-isolated observation:** Run expensive Stage 2 counterfactual probes on saved snapshots in separate read-only worker processes so probe memory and GC never perturb production runs.
3. **Drop within-world speculative parallelism from the baseline roadmap:** Keep the single-threaded deterministic engine canonical; revisit within-world concurrency or Metal/native kernels only if T4 profiling proves single-world throughput is genuinely prohibitive.

---

## 16. Verification and testing

Use a zero-dependency assertion harness checked into `tests/`. Every fixture is versioned data with exact expected outcomes; property tests run thousands of randomized sequences with trace shrinking.

| Fixture | Required outcome |
|---|---|
| `F00` empty/inert world | No spontaneous execution; clock advances cleanly; zero-consing PRNG check |
| `F01` simple binary reaction | Exact match, bit flip, ledger cost (`S1-FLIP`) |
| `F02` parallel edge and occupied port | Distinct ports accepted; duplicate/overcapacity rejected (`:blocked-port`) |
| `F03` invalid syntax and mutation | Inert invalid ribbon; valid edit activates carrier and invalidates cache |
| `F04` transaction rollback | Zero partial edits, base $1\text{ U}$ fee retained, no ID/pool leak |
| `F05` matter/energy accounting | Exact conservation across allocation, transfer, diffusion, seepage, release, dissolution |
| `F06` encapsulation with crossing edge | Remapping preserves exterior edge incidence and port reservation |
| **`F06b` nested encapsulation with parent binding** | Encapsulating a child port reserved by the parent shell cleanly redirects the parent binding through `new-shell:P0` with balanced matter/reservations |
| `F07` three-level nested scope | Signal crosses exactly one hop per `OP_SEND`/`OP_RECV`; no direct descendant match |
| `F08` cyclic ownership attempt | Rejected atomically; interaction cycles still permitted |
| `F09` starvation and dissolution | Grace counted accurately, shell released, no lost descendants or resources |
| `F10` self-modifying carrier | `OP_EDIT_DATA` on own `:code` port alters subsequent reaction cleanly |
| `F11` generator creates generator | New carrier edits another carrier; causal lineage trace exact |
| **`F11b` endogenous copy/splice in v0.2 DSL** | `S8-SPLICE` copies 1–2 tokens; a separate flag-1 fixture copies 3–4. Use the shared 32-edit, 256-match-check and 512-instruction caps, invalidating target cache |
| `F12` module composition | `OP_CALL`/`OP_RET` matches reference composition effects and costs; stale target fails |
| `F13` call cycle and fuel exhaustion | Bounded rollback (`:vm-budget`), no host recursion crash |
| `F14` checkpoint replay | Bit-for-bit identical logical state and event sequence after resume |
| `F15` decorative nesting | High physical depth classified with zero validated functional transitions |
| `F16` homogeneous blob | Correct giant-component and low-diversity classification |
| `F17` noise/churn | High structural novelty but low repeatable behavior and retention |
| `F18` functional two-level hierarchy | Dual probes (isolated + in-situ) detect unique coordinated capability; controls fail it |
| `F19` independent seeds and worker order | Identical per-seed outputs in serial and multi-process ensemble modes |
| `F20` rule-free B0 | Expected freeze without perturbation; no hidden rule synthesis |
| `F21` cap saturation | Explicit `:match-budget` / `:vm-budget` / `:scope-cap` outcome |
| **`F22` seepage & fossil collapse boundary** | Lean B1 seeds survive $>20$ upkeep epochs in source patches with mutation off; an unfed 40-edge composite with two inward pores and zero opening U incurs upkeep misses (record shell survival and edge loss separately); a sealed shell starting empty with no active transfers dissolves on its fourth missed shell payment |
| **`F23` strict vs. forgiving mutational viability** | Measures viable-edit fraction of `S7-MUTATE` / `S8-SPLICE` under `:strict` vs. `:forgiving` decoding (if `:strict` $<2\%$, `:forgiving` is primary discovery arm) |

---

## 17. Build roadmap and acceptance criteria

Build vertical slices with runnable CLI outputs, tests, and ledger checks at every milestone. Insert an explicit **Physics Viability Spike (M4.5)** right after M4 to validate real chemistry dynamics before investing heavily in reporting infrastructure or large-scale batch orchestration.

| Milestone | Work and deliverables | Acceptance gate | Runs after completion |
|---|---|---|---|
| **M0** | ASDF systems, package boundaries, CLI skeleton, config validator, unboxed SplitMix64 PRNG, test harness | Clean load, deterministic PRNG vectors, `0 bytes consed` PRNG check, nonzero failure exit | `F00`, CLI smoke |
| **M1** | Flat graph store (`vertex`, `port-record`, `scope`, `patch`, `hedge`), `ledger`, reusable `tx-overlay` | `F01`, `F02`, `F04`, `F05` plus randomized conservation property tests | `E00/T0` |
| **M2** | Active-scope scheduler, fast/upkeep epochs, diffusion/seepage, anchored matcher, `v0.2-ribbon` codec & VM, **minimal checkpoint/replay** | Exhaustive matcher comparison, `F14` minimal replay, budget failures distinguished | `E00/T1`, `E01` fixed T1 |
| **M3** | `OP_EDIT_DATA`, `OP_COPY_SLICE`, `OP_SETROLE`, `OP_MOVE`, strict/forgiving decoders, 9-rule B1 catalog, provenance | `F03`, `F10`, `F11`, `F11b`, `F20`, `F23`; no host repair | `E02` B0/B1 T1 |
| **M4** | Nested scopes, `OP_ENCAP2` (with **parent-binding redirection**), `OP_RELEASE`, `OP_BIND`/`OP_UNBIND`, transfers, dissolution | `F06`, `F06b`, `F07`–`F09`, `F22`, nested ledger & round-trip tests | `E04` T1, `E05` pilot |
| **M4.5 (Spike)** | **Physics Viability Spike:** exploratory T1/T2 sweeps on seed persistence, fossil collapse, and mutational viability | B1 seeds survive $>20$ upkeep epochs; fossils collapse; viable mutation rate confirmed; freeze v0.2 cost table & decoder mode | Dedicated viability runs of at least 344,064 attempts (21 upkeep epochs); ordinary T1 stops by epoch 16 |
| **M5** | Callable physical modules (`OP_CALL`/`OP_RET`), bytecode cache, bounded reflection | `F12`, `F13`, cache-independent semantics | `E03` T1–T2, `E07` pilot |
| **M6** | Hardened versioned checkpoints, immutable snapshots, Stage 1 telemetry metrics, consolidated Markdown/CSV reporting | `F14`–`F17`, deterministic metrics, backward-readable run data | `E00`–`E05` T1 regression |
| **M7** | Stage 2 dual counterfactual probes (isolated + in-situ knockouts), causal lineage, retained novelty evaluator | `F18` plus negative controls and known effect-size recovery | `E03`–`E07` T2 screening |
| **M8** | OS-process ensemble runner, profiling, batch aggregation, optional `analysis/` stats/plots | `F19`, `F21`, serial/multi-process identity, benchmark report | `E02`–`E07` T3 confirmation |
| **M9** | Large-scale and long-horizon experiments, cap sensitivity, alternative physics branches | Stable memory/trace behavior, replay, documented stop conditions | `E06`/`E08` T4–T5 |

### 17.1 First development session (concrete M0 -> M1 order)

1. Initialize `rhg.asd`, `scripts/rhg.lisp`, and `src/util/prng.lisp` (using the Section 4.1 unboxed SplitMix64 and FNV-1a-64 code); verify `0 bytes consed` on $10^6$ draws and passing `F00`.
2. Implement `src/store/store.lisp` and `src/physics/ledger.lisp` (Section 4.2 structs, flat `ports` vector, $16 \times 16$ patches, `active-anchors`, and global conservation verifier).
3. Implement `src/tx/tx.lisp` (Section 4.3 `tx-overlay`) supporting `OP_FLIP`, `OP_SETBIT`, `OP_NEWATOM`, `OP_DELATOM`, `OP_ADDEDGE`, and `OP_DELEDGE`.
4. Build and pass fixtures `F01`, `F02`, `F04`, `F05` after every edit via `sbcl --noinform --script scripts/rhg.lisp test`.
5. Implement the `v0.2-ribbon` decoder (`pack-token` / `rule-cache`) and anchored matcher for `S1-FLIP` and `S2-BOND`; run a $256$-atom `E01` smoke universe verifying attempt statistics, seepage/upkeep accounting, and exact conservation.

---

## 18. Expected failure modes and response protocol

| Failure | How to identify it | Next diagnostic experiment |
|---|---|---|
| All rules inert | Valid-carrier and match-rate metrics | Check `F23`; switch `:strict` $\to$ `:forgiving`; verify codec/matcher and seed placements |
| Energy starvation | `:no-energy` rate and spent accumulation | Check `F22`; sweep source rate, $W$ diffusion cap, and upkeep interval |
| Connectivity blob | Dominant component and low functional diversity | Edge upkeep and port-cap ablation; verify passive seepage ceiling |
| Frozen compartments | Low interior activity, zero interface traffic | Sweep seepage rate, local interior contact bucket, and transport seeds |
| Wrapping treadmill | High physical depth, zero validated transitions | Shell upkeep sweep, random hierarchy control, unary-wrap check |
| Syntax parasitism | Rule count and edit activity grow without retained behavior | Syntax mass/cost sweep; isolate `OP_EDIT_DATA`/`OP_COPY_SLICE` arms |
| Homogeneous successful lineage | Low diversity with sustained activity | Source heterogeneity and `OP_MOVE` mobility sweep; never inject fitness |
| Mutation destroys accumulated structure | High turnover, low persistence and reuse | Lower exogenous perturbation; check `:code` port revocation (`OP_UNBIND`) |
| No useful abstraction | `OP_CALL` unused or merely expensive wrapper | Verify `F12`; compare explicit ribbon length cap ($64$) vs. call reuse |
| Cap-induced plateau | Frequent `:match-budget`, `:vm-budget`, or `:scope-cap` hits | Sweep one cap upward at a time with matched physical budgets |
| Runaway host memory | Trace/cache growth without matter growth | Bound diagnostic buffers, profile allocations, checkpoint |
| Evaluator false positive | High score on `F15`–`F17` null fixtures | Fix metric, bump estimator version, rerun from unchanged snapshots |
| No functional transition at any size | Null paired $\Delta Q$ across isolated & in-situ probes | Report negative result; test reaction complementarity or alternative substrate |

---

## 19. Follow-on branches after the main experiment

1. **Minimal physics branch:** replace 6-bit role tags with binary structural encodings; replace `:code` port primitives with fully internal writer structures; quantify how much grammar can be removed before bootstrapping fails.
2. **Strict membrane branch:** turn off passive composite $U$ seepage and $W$ venting to test whether active metabolic pumping can evolve from a seepage-bootstrapped lineage if seepage is annealed to zero.
3. **Constructive chemistry branch:** add reaction complementarity and conserved material species to test whether richer interaction semantics accelerate specialization.
4. **Causal abstraction branch:** investigate multi-event protocols whose external behavior remains invariant under internal component replacement.
5. **Adaptive scaling branch:** test whether higher-level modules reduce the work/matter search burden for subsequent innovations as inventory scales.
6. **Cross-substrate branch:** layer generic observer adapters onto RHG snapshots to compare directly against flat graph rewriting, cellular automata, and artificial chemistries.

---

## 20. Definition of success and deliverables

A minimal successful implementation is an instrument with deterministic reference semantics, documented `v0.2-ribbon` physical laws, passing `F00`–`F23` unit/property/replay tests, physical rule modification and splicing, recursive containment with parent-binding redirection, causal logs, and dual counterfactual measurement. A successful scientific result is stronger: a repeatable behavior invented within a universe, retained and subsequently reused, causally dependent on earlier innovations, and enabling a higher-level capability beyond matched controls—ideally with two successive independently validated transitions continuing at increased time and inventory.

Final deliverables: repository and reproducible SBCL CLI; `docs/semantics.md` and `docs/rule-isa.md`; `F00`–`F23` fixture catalog; independent two-stage observer; all experiment manifests; per-run CSVs and consolidated Markdown batch reports; checkpoint/replay support; Apple Silicon performance benchmarks; and a research summary stating supported, contradicted, and unresolved hypotheses.

---

## Appendix A. Implementation references and limitations

- SBCL User Manual: `https://sbcl.org/manual/index.html` (command-line options, profiling, raw struct slots, `sb-ext:run-program`).
- ASDF documentation: `https://asdf.common-lisp.dev/` (system definitions and loading).
- Common Lisp HyperSpec: `https://www.lispworks.com/documentation/HyperSpec/Front/index.htm` (standard language semantics).
- Conceptual antecedents: hierarchical graph rewriting, reflexive artificial chemistry, major evolutionary transitions, and endogenous compositional abstraction.

A review smoke check on SBCL 2.6.10 loaded the three source blocks, instantiated the transaction overlay, and obtained E220A8397B1DCDAF on the first SplitMix64 draw from seed zero. Allocation and engine behavior still require measurement. Resource rates, passive seepage ceilings, ribbon encoding, decoder modes, and probe thresholds remain explicit starting hypotheses to be stress-tested during the M4.5 Physics Viability Spike before freezing physics for T3 confirmatory runs.