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

The M2 strict decoder recognizes the fixed subset of the v0.2 ISA. It accepts the four vertex binders, exact-arity edge patterns, guards 0x08–0x0F, and the six M1 edit operations. Syntax outside this subset is inert. The executor reads a cached decode of the physical chain and uses the M1 transaction API. A failed match or invalid executable carrier still pays the base fee when affordable.

The scheduler samples uniformly among root vertices in patches that can contact a carrier, then uniformly among carrier shells in the chosen patch's neighborhood. It selects uniformly from up to eight valid matches after a maximum of 256 candidate checks. Candidate order and schedule rebuilds are deterministic by slot ID. An unfruitful search that cannot complete within fuel reports `:match-budget`. No inner syntax atom is a root anchor. The derived schedule rebuilds when root membership changes.

Every 4,096 attempts, undirected cardinal patch pairs diffuse spent energy from one opening snapshot. Sources recycle local spent energy into active energy, then carriers vent spent energy and request active energy through inward bindings. Sibling pore requests draw from a single parent opening balance. Integer proportional grants use largest fractional remainder, with epoch-rotated stable binding order for ties. These fast epochs conserve total tokens even when the total request exceeds parent supply.

Every fourth fast epoch, root edges owe 1 U to their recorded construction payer. Ribbon links and bindings each owe 1 U and shells owe 2 U to their interior pool. Each payer visits its obligations in stable order with a rotating start. Payment moves active energy to spent and resets that object's missed-payment count. Four consecutive misses trigger removal. Cleanup visits overdue root edges, interior links, bindings, and shells in that order. Removing a binding detaches any edge at its exterior port.

Shell collapse releases surviving atoms and links into the former shell's patch, assigns new root handles, and moves the remaining interior resources to the parent. Released links keep their miss counts and use the receiving patch as payer. Loss of the execution binding removes the shell from the scheduler's carrier list. Loss of an internal link makes the strict decode inert. A collapse can push a root patch above 64 vertices. Transactions may edit an overfull patch up to its opening occupancy. Maintenance records the largest overflow.

The fixed-rule checkpoint has a version and a checksum. It records balances and sources, sparse root slot IDs, free order and generations, physical carrier contents and missing links or bindings, missed payments, clock and epoch, PRNG state, and outcomes. A local atomic rename publishes each complete checkpoint. Restore rebuilds derived port incidence, scheduler indexes, and decode caches. A version-1 checkpoint resumes with upkeep disabled, the physics under which it was created.

## Engineering smoke profile

The E01 smoke manifest starts with 256 ordinary atoms, 64 ordinary edges, and eight supplied S1/S2 carriers. It uses a 4 × 4 grid with 80 matter and 512 energy tokens per patch. Four designated source patches each host one S1 and one S2 carrier. Atom states come from a separate initialization stream. Each patch builds its ordinary graph in one paid transaction before the attempt clock starts. All resulting counts and costs are included in the ledger.

The 8,192-attempt smoke uses the first two fast resource epochs. The [longer panel](fixed-viability.md) exercises upkeep with paired seeds for the fixed, no-upkeep, B0, and uniform-source conditions. Mobility enters in M3. The executor and derived indexes still allocate host objects.

# M3 strict variation and mobility

The strict decoder also accepts `OP_SETROLE` (0x12), `OP_EDIT_DATA` (0x1F), `OP_COPY_SLICE` (0x20), and `OP_MOVE` (0x23). Code edits address a carrier through its P1 binding. Read access admits `:out` or `:both`. Write access admits `:in` or `:both`. The source and destination must be local to the paying patch. This slice operates on intact physical chains, including chains whose byte sequence decodes to an inert program.

For `OP_EDIT_DATA`, the selector is a primitive and the number of its occupied ports modulo four selects role substitution, bit flip, insertion, or deletion. Its role modulo the destination length selects the cursor. With a protected head, the cursor is at least one. Deletion always protects the head. Insertion after a single-token chain is allowed at the head. Substitution and insertion read a primitive payload. A substitution changes the role and a bit flip changes the state. Insertion and deletion move 2 M between the paying patch and the physical chain. Substitution, flip, and deletion cost 2 U, and insertion costs 4 U, plus the attempt fee when a reaction starts the transaction.

For `OP_COPY_SLICE`, the selector's degree chooses one to two or one to four tokens, according to the flag. The selector's role gives separate source and destination cursors modulo their chain lengths. The source cursor skips the head in a multi-token chain. A slice that crosses the source end fails with `:no-match`. Copying stages a contiguous snapshot of the source and inserts it after the destination cursor. It costs 2 + 2k U, 2k M, and 1 + 2k edits for k tokens.

Successive operations see projected bits, roles, incidence, and ribbons. The running reaction holds its original decoded program. Later attempts see the latest committed physical version. The destination version advances for each committed edit. A link retarget preserves its handle and upkeep arrears. Rollback restores the original graph, version, and balances apart from the base attempt fee. Ribbon operations still allocate bounded scratch copies of the affected interiors.

`OP_SETROLE` increments a primitive's role modulo 64 or copies the anchor's role, for 1 U. `OP_MOVE` spends 2 U to move a local root vertex one cardinal step. Direction is determined by the vertex's state and the instruction flag. Carrier shells use their stored zero bit. A rule may move another shell. The interpreter rejects movement of its own shell, moves that would put a contact edge outside its radius, and moves that exceed destination occupancy limits. Existing edges keep their construction payers.

Version-3 checkpoints preserve the sparse inner atom and edge slots, allocator order, binding permissions, missed payments, and carrier versions. Version-1 and version-2 checkpoints still load. The strict variation fixtures cover authored self-editing, explicit paid recovery from an inert byte sequence, all four splice sizes, movement, and replay. The next section covers the two decoder modes and the provenance of committed edits.

## Decoder modes and provenance

`:decoder-mode :strict` requires a complete physical chain and exact syntax. `:forgiving` decodes the chain reachable from the execution binding. It skips padding and stray markers in opcode positions, groups pattern instructions and guards ahead of actions, and discards an incomplete final instruction. Valid typed operands retain their meaning. For an invalid operand, the decoder maps its role modulo the number of bound registers or modulo four for ports. An unsupported opcode in instruction position makes the carrier inert in either mode. Decoder normalization leaves all physical atoms and edges in place.

The E02 engineering profile uses a 4 × 4 grid and places the nine B1 ribbons at patches 0, 2, 8, and 10. This gives 608 atoms, 444 edges, 36 shells, 72 bindings, and 440 inactive matter at initialization. The total matter is 1,600. Patch reserves sum to 2,048 active and 6,144 spent tokens after paid ordinary initialization. B0 retains the same initial resources and ordinary graph, with the 776 units of carrier matter left inactive.

Set `:editable-ribbons nil` to disable both code-writing operations. Retagging ordinary atoms and upkeep damage have their normal effects in this control. The scheduler still selects eligible supplied rules so rejected proposals follow the usual attempt charging policy.

Committed ribbon events record the operation, attempt, actor and target identities and versions, the anchor, and a versioned splice donor when applicable. Direct fixture edits are labeled separately from rule-driven edits. Maintenance records link and binding loss and terminates a version's lineage when its shell dissolves. Counts by origin persist for the whole run. The in-world history retains the most recent 256 events in order and read APIs return copies. A paid rewrite can increment the version even when the bytes compare equal. The version-4 checkpoint records the mode, edit policy, recent event window, and total event counts. Versions 1–3 load as strict editable worlds with empty provenance histories.

The engineering comparison uses four seeds per arm and 65,536 attempts. Formation of new shells, exogenous perturbation and B0-G, and the held-out behavioral retention protocol are outside this run. See [ribbon viability](ribbon-viability.md) for the fixed denominators and results.
