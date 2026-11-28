# M1 flat reference engine

The M1 world has a single root scope on a toroidal patch grid. The default grid is 16 × 16. A primitive has a bit, the DATA role, and four port slots. Each port may hold one incident hyperedge. A binary or ternary edge uses distinct vertices whose patches are pairwise within Manhattan distance one on the torus. Distinct port sets allow parallel edges. Each patch admits up to 64 atoms.

World inventory consists of live atoms, live edges, and inactive matter. Every live atom and edge holds one unit. The other ledger counts active and spent energy. An edit fee moves energy from active to spent in the executing patch. Deleting an edge returns its construction matter to its recorded payer. Deleting an atom returns its matter to its patch.

## Transaction API

Construct a supplied test world with `rhg.engine:make-flat-world`. Initial reserves are a list of rows in the form `(patch-id inactive-matter active-energy spent-energy)`. Other patches start empty. World reads through `atom-state`, `port-edge`, `patch-balances`, and `inventory` reflect committed state. `validate-world` checks both totals, incidence in both directions, patch occupancies, and allocator consistency.

`rhg.engine:transact` takes a world, a paying patch, and a function that receives the transaction ticket. Each authorized attempt with at least 1 U pays the attempt fee on entry. Use `begin-tx`, `commit-tx`, and `abort-tx` when staging edits across calls. A world accepts one active ticket in its single-threaded engine. These calls are below the scheduler and leave the attempt clock to its caller.

| Edit | Active energy cost | Matter change |
|---|---:|---|
| `tx-flip`, `tx-set-bit` | 1 | None |
| `tx-new-atom` | 2 | 1 from the paying patch into the new atom |
| `tx-delete-atom` | 1 | 1 returned to the atom's patch |
| `tx-add-edge` | 1 + arity | 1 from the paying patch into the new edge |
| `tx-delete-edge` | 1 | 1 returned to the edge's construction payer |

An edit's explicit vertex arguments must be in the paying patch's contact neighborhood. Edge deletion takes one such vertex and port and clears every incidence of the selected edge. Atom deletion requires all four ports to be free. An edge endpoint is written as `(list vertex-handle port)`.

Each successful operation returns `:staged`. Creation also returns a handle that subsequent operations in the same transaction can use. Committed handles carry slot IDs and generations. An aborted creation handle stays invalid even if its numerical slot and generation are later assigned to a different handle. A committed deletion frees its slot for a later transaction.

Edits observe staged changes and reserve resources as they go. The first rejected operation or the 32-edit limit causes the whole candidate event to fail. Abort, rejection, and an escaping callback discard staged changes and preserve the base attempt fee. An unaffordable or conflicting begin leaves the world untouched.

## Evidence and scope

F01 supplies the S1 pattern by hand and verifies its flip and energy charge. The matcher comes in M2. F02 covers binary and ternary edges, parallel incidence, port conflicts, and patch locality. F04 checks that rollback preserves ports, balances apart from the attempt fee, and ID reuse. F05 covers the flat construction, deletion, and refund portion of conservation. Resource epochs, membrane transfers, and dissolution enter in later milestones. The overlay is reusable and bounded by the event's edit limit. It still allocates staged records and commit bookkeeping.

# M2 fixed-rule execution

Fixed carriers add one layer of owned scope to the M1 store. Each carrier is a root vertex with an interior made of role/state atoms and P1-to-P0 edges. The exterior execution port binds to the head's P0. The optional code port binds to the head's P2. Construction debits one matter per shell, atom, link, and binding. The carrier's interior energy is transferred from its patch during installation. The ledger counts the underlying graph independently of the decoded cache.

The strict decoder recognizes the M2 fixed subset of the v0.2 ISA. It accepts the four vertex binders, exact-arity edge patterns, guards 0x08–0x0F, and the six M1 edit operations. Syntax outside this subset is inert. The executor reads a cached decode of the physical chain and uses the M1 transaction API. A failed match or invalid executable carrier still pays the base fee when affordable.

The scheduler samples uniformly among root vertices in patches that can contact a carrier, then uniformly among carrier shells in the chosen patch's neighborhood. It selects uniformly from up to eight valid matches after a maximum of 256 candidate checks. Candidate order and schedule rebuilds are deterministic by slot ID. An unfruitful search that cannot complete within fuel reports `:match-budget`. No inner syntax atom is a root anchor. The derived schedule rebuilds when root membership changes.

Every 4,096 attempts, undirected cardinal patch pairs diffuse spent energy from one opening snapshot. Sources recycle local spent energy into active energy, then carriers vent spent energy and request active energy through inward bindings. Sibling pore requests draw from a single parent opening balance. Integer proportional grants use largest fractional remainder, with epoch-rotated stable binding order for ties. These fast epochs conserve total tokens even when the total request exceeds parent supply.

The fixed-rule checkpoint has a version and a checksum. It records balances and sources, sparse root slot IDs, free order and generations, physical carrier contents, clock and epoch, PRNG state, and outcomes. A local atomic rename publishes each complete checkpoint. Restore rebuilds derived port incidence, scheduler indexes, and decode caches. The fixed carrier shape permits a lossless encoding of its chain and bindings as bytes and the code-port flag.

## Engineering smoke profile

The E01 smoke manifest starts with 256 ordinary atoms, 64 ordinary edges, and eight supplied S1/S2 carriers. It uses a 4 × 4 grid with 80 matter and 512 energy tokens per patch. Four designated source patches each host one S1 and one S2 carrier. Atom states come from a separate initialization stream. Each patch builds its ordinary graph in one paid transaction before the attempt clock starts. All resulting counts and costs are included in the ledger.

The 8,192-attempt smoke uses only the first two fast resource epochs. It covers scheduled execution and conservation. It leaves upkeep, dissolution of unpaid physical objects, and the full E01 viability comparison for the rest of M2. The checkpoint format covers this fixed-rule slice. Matcher bounds and replay have direct fixtures. The executor and derived indexes still allocate host objects.
