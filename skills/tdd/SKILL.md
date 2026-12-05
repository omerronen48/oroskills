---
name: tdd
description: Test-driven development. Use when the user wants to build features or fix bugs test-first, mentions "red-green-refactor", or wants integration tests.
---

# Test-Driven Development

TDD is the red → green loop. This skill is the reference that makes that loop produce tests worth keeping: what a good test is, where tests go, the anti-patterns, and the rules of the loop. Every section applies on every cycle: consult them before and during the loop, not after.

When exploring the codebase, read `GLOSSARY.md` (if it exists) so test names and interface vocabulary match the project's domain language, and respect ADRs in the area you're touching.

## What a good test is

Tests verify behavior through public interfaces, not implementation details. Code can change entirely; tests shouldn't. A good test reads like a specification: "user can checkout with valid cart" tells you exactly what capability exists, and it survives refactors because it doesn't care about internal structure.

See [tests.md](tests.md) for examples and [mocking.md](mocking.md) for mocking guidelines.

## Seams: where tests go

A **seam** is the public boundary you test at: the interface where you observe behavior without reaching inside. Tests live at seams, never against internals.

**Test only at pre-agreed seams.** Before writing any test, write down the seams under test and confirm them with the user. No test is written at an unconfirmed seam. You can't test everything, so agreeing the seams up front is how testing effort lands on the critical paths and complex logic instead of every edge case.

Ask: "What's the public interface, and which seams should we test?" Give each proposed seam a one-line note on what it catches and what it misses.

When the shape of that interface is itself in question (how deep the module is, where the seam belongs, what the interface should expose), call the Skill tool with "codebase-design" for the vocabulary. It is the shared source of the module, interface, depth, seam, adapter, leverage and locality terms, and it is a reference to consult, not a session to run.

## Anti-patterns

- **Implementation-coupled**: mocks internal collaborators, tests private methods, or verifies through a side channel (querying the database instead of using the interface). The tell: the test breaks when you refactor but behavior hasn't changed.
- **Tautological**: the assertion recomputes the expected value the way the code does (`expect(add(a, b)).toBe(a + b)`, a snapshot derived by hand the same way, a constant asserted equal to itself), so it passes by construction and can never disagree with the code. Expected values must come from an independent source of truth: a known-good literal, a worked example, the spec.
- **Horizontal slicing**: writing the tests for every slice first, then all implementation. Bulk tests verify _imagined_ behavior: you test the _shape_ of things rather than user-facing behavior, the tests go insensitive to real changes, and you commit to test structure before understanding the implementation. Work in **vertical slices** instead: one test → one implementation → repeat, each test a **tracer bullet** that responds to what the last cycle taught you.

## Who writes the test

The agent that makes a test pass never writes it (loop-kernel §8). Each slice has two authors:

1. **Test author.** Dispatch the `oro-tester` subagent (test-first mode, fresh context) with the slice's ticket or spec and the agreed seams. It writes the slice's tests, shows them red because the behaviour is missing, and reports the test files. No implementation exists yet, and it never writes any.
2. **Lock.** Commit the tests, then: `mkdir -p .loop && shasum -a 256 <test files> >> .loop/test-lock && git rev-parse HEAD > .loop/lock-ref`. `.loop/` must be git-ignored. From here the `guard-edits.sh` hook denies edits to those files, and `test-guard.sh` catches edits made any other way.
3. **Coder.** Write only enough code to make the locked tests pass. Never edit, skip or weaken a locked test, change test config, or special-case test inputs.
4. **Check.** Run the slice's tests, then `bash ~/.claude/skills/loop-kernel/test-guard.sh "$(cat .loop/lock-ref)"` (`.claude/skills/loop-kernel` for a project install). Both must be green before the next slice.

If a locked test is wrong, stop and write a `TEST-DISPUTE:` block (the test, why it contradicts the ticket or spec, the proposed correction). The user rules on it, or a fresh blind reviewer in an unattended run. Upheld: `oro-tester` (dispute-fix mode) amends it and it is re-locked. Never work around it.

If your dispatch says the tests are already committed and locked, skip steps 1 and 2: you are the coder.

The lock only grows during a run. The owning pipeline clears `.loop/` when the run ends; standalone, `rm -rf .loop` once the work is merged.

## Rules of the loop

- **Red before green.** The locked test is red first, then only enough code to pass it. Don't anticipate future tests or add speculative features.
- **One slice at a time.** One ticket or behaviour per cycle: its tests, the lock, its minimal implementation. The test author never writes tests for a later slice, so each slice's tests respond to what the last cycle taught you.
- **Refactoring is not part of the loop.** It belongs to the review stage (see the `blind-review` skill), not the red → green implementation cycle.
