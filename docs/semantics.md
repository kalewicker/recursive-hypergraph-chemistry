# M1 flat reference engine

The world has a single root scope on a toroidal patch grid. The default grid is 16 × 16. A primitive has a bit, the DATA role, and four port slots. Each port may hold one incident hyperedge. A binary or ternary edge uses distinct vertices whose patches are pairwise within Manhattan distance one on the torus. Distinct port sets allow parallel edges. Each patch admits up to 64 atoms.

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
