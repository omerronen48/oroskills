---
name: create-proof-skill
description: "Generate a project-local prove-<app> skill: an invariant ledger for the repo's pure logic, each invariant machine-checked (Kani proofs and proptest properties in Rust). Use for /create-proof-skill."
disable-model-invocation: true
---

# Create a proof skill

Example tests check the cases someone thought of. An **invariant** is a statement that holds for every input, and a machine that checks it finds the inputs nobody thought of. This skill generates `.claude/skills/prove-<app>/`: a ledger of the repo's invariants, each one bound to a check a machine runs, plus the recipe the test author follows to add more. You write its output for the next agent, which reads it cold, mid-ticket.

A proof here is always machine-checked. A proof written in prose is a comment.

## 1. Find the provable cores

Read `GLOSSARY.md` and the ADRs (locations in `docs/agents/domain.md`) first, then the code. A **core** is logic whose result depends only on its arguments: parsers and encoders, money and quantity arithmetic, state machines, permission and validation rules, ordering, scheduling, anything with index or size arithmetic. IO, UI and glue code are driven by `verify-<app>`, not proven here.

List every core with its path and public entry points. When the logic is tangled into IO, name the function to extract and leave it out of the ledger until a ticket extracts it. Done when every module is either listed as a core or dismissed with a one-word reason.

## 2. Derive invariants

For each core, walk every row. The rows are how you find statements the user never wrote down.

| Class | Statement shape |
|---|---|
| Safety | no panic, no arithmetic overflow, no out-of-bounds, for any input |
| Round-trip | `decode(encode(x)) == x`; `parse(print(x)) == x` |
| Idempotence | `f(f(x)) == f(x)` (normalise, dedupe, migrate) |
| Conservation | a total is unchanged by a transfer, split, merge or reorder |
| Monotonic | more input never yields less output; an order or a counter never goes backwards |
| Oracle | the fast path equals a naive ten-line reference implementation |
| Metamorphic | a known change to the input causes a known change to the output |
| State machine | after any sequence of commands, the state satisfies the type's rules and no forbidden transition happened |
| Domain | a rule from the glossary, an ADR or a spec, stated for all inputs |

Write each invariant as one plain sentence a product owner could reject, with an ID (`INV-<core>-<n>`).

## 3. Human gate

Safety, Round-trip and Oracle invariants are **universal**: they need no approval. Every other row is a claim about what the app is supposed to do, so show those sentences to the user in one list and ask which are true of their product. A struck invariant goes in the ledger as `rejected` with the user's reason, so a later run does not propose it again. Ask once, as one list.

## 4. Bind each invariant to the strongest check that fits

Take the first rung that fits the core. For a stack other than Rust, pick that stack's equivalent of each rung and write those into the generated skill instead.

1. **Kani proof** (`#[kani::proof]`, run by `cargo kani`): a real proof over the compiled code for every input within the stated bounds, and it checks Safety with no assertions written. Fits integer and index arithmetic, fixed-size data, small state machines. Loops need an unwind bound; state every bound in the ledger, because the proof says nothing beyond it.
2. **State-machine model test** (`proptest-state-machine`): random command sequences against a simple reference model. Fits stateful cores.
3. **Property test** (`proptest`): random search with shrinking, no proof. Fits strings, collections, floats, anything Kani times out on.
4. **`loom`**: every interleaving of a small concurrent test. Fits lock and atomics code.

Install what the rungs need as dev-dependencies and tools. Take each tool's syntax, install steps and limits from its own docs and `--help`, never from memory. Put Kani harnesses under `#[cfg(kani)]` so a normal build ignores them.

Each bound check must go **red** once before it counts: change one operator or boundary in the core, see the check fail with a counterexample, revert. A check that stays green on the mutant is vacuous: tighten it or delete it. For a Kani harness with `kani::assume`, also add a `kani::cover!` and see it reached, so the assumptions do not exclude every input.

A check that goes red on the unmodified code is the skill working. Keep the invariant as written and report the counterexample to the user, who rules whether the code or the invariant is wrong. Until the ruling, commit the check ignored, with ledger status `violated` and the counterexample.

## 5. Generate the skill

Write `.claude/skills/prove-<app>/SKILL.md` with frontmatter (`name: prove-<app>`, and a `description` naming the app and "invariants, proofs, property tests") and these sections, each filled from what steps 1–4 found:

- **Run:** the exact commands that run every check, and the one that runs a single invariant by ID. State which ones CI runs; a slow Kani run can be a separate job.
- **Cores:** the list from step 1, with the functions still waiting for extraction.
- **Adding an invariant:** the class table, the rung ladder as chosen for this repo with one real harness from this repo per rung as the exemplar, and the red-once rule. A test author working a ticket in a core writes the ticket's behaviour as an invariant first and examples second. An invariant it adds from the Safety, Round-trip or Oracle rows is `active` at once; any other is `proposed`, still runs, and is listed in the PR body for the human to confirm.
- **When a check goes red:** the counterexample is the finding. Minimise it, add it as a named regression test, and fix the code. The invariant changes only through a `TEST-DISPUTE:`.

Write `.claude/skills/prove-<app>/invariants.md`, the ledger: one row per invariant with ID, sentence, class, core, rung, bounds, harness path, status (`active`, `proposed`, `violated`, `rejected`) and the mutation that turned it red.

## 6. Prove the generated skill before handing it over

Run its **Run** section from a clean checkout. Done when every `active` row is green on the real code, has a recorded red, and every `violated` row has a counterexample the user has seen. An unrun proof skill is a draft.

## 7. Save it where the test author finds it

Commit `.claude/skills/prove-<app>/` with the harnesses and dependency changes: `test: add the prove-<app> skill and its invariants`. The `oro-tester` agent looks for `.claude/skills/prove-*/SKILL.md` and follows its **Adding an invariant** section. Re-run `/create-proof-skill` after a ticket extracts a new core; it adds to the ledger and keeps every existing row.
