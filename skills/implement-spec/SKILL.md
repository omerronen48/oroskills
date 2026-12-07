---
name: implement-spec
description: "Implement the result of /to-spec and /to-tickets in code."
disable-model-invocation: true
---

You have been provided a spec. This spec should have tickets associated with it, describing how to implement the spec.

The issue tracker should have been provided to you. If not, tell the user to run `/setup-oro-skills`.

The goal is the entire spec implemented on a single **integration branch**, with every ticket resolved the way the issue tracker closes work.

The tickets are not a list of steps. They are a **task graph** with blocking relationships between them. This means there is always a **frontier** of tickets which are ready to be grabbed.

Start every subagent with a fresh context window.

Communication to and from subagents should be sparse. Communicate primarily through **context pointers**: to the spec, tickets, research notes, and previous commits. Don't duplicate information already available via pointers.

**Implementer subagents** should be run in the background where possible for maximum concurrency.

## Steps

1. Read the spec and tickets to understand the task graph.

2. (optional) Use an **exploration subagent** to conduct any exploration required by the tickets - relevant codebase files or external documentation. Ensure the exploration subagent can save files - it should save its markdown notes in a directory outside the repo, accessible by all future subagents. This lets **implementer subagents** focus on implementation rather than exploration.

3. Create the integration branch. If the issue tracker closes work through PRs, or the user asks for one, open a draft PR after the first merge in step 5 (a branch with no commits ahead of main can't open one), marked as closing the spec and tickets.

4. For each ticket on the frontier, in its own worktree on its own branch based on the integration branch, tests come first and from a different agent (see the `tdd` skill, "Who writes the test"):
   - dispatch a fresh `oro-tester` subagent (test-first mode) in that worktree with pointers to the ticket and the spec; it writes the ticket's tests and shows them red;
   - commit the tests and lock them in the worktree: `mkdir -p .loop && shasum -a 256 <test files> >> .loop/test-lock && git rev-parse HEAD > .loop/lock-ref`;
   - only then dispatch a fresh **implementer subagent** in the same worktree, telling it the tests are committed and locked. It calls the Skill tool with `tdd` as the coder, makes the locked tests pass without touching them, and merges the integration branch tip into its own branch before reporting done;
   - run `bash ~/.claude/skills/loop-kernel/test-guard.sh "$(cat .loop/lock-ref)"` in the worktree. A violation sends the ticket back to a fresh implementer with the output;
   - call the Skill tool with `blind-review` on the ticket's branch: fixed point = the integration branch, spec source = the ticket, Standards and Spec axes only (the Quality, Minimal and Behaviour axes run once, in step 7: structure is judged on the whole change, and parallel worktrees would fight over one running app). A `[P0]`–`[P2]` finding sends the ticket back to a fresh implementer with the findings;
   - 3 attempts per ticket in total. After the third, park the ticket (leave it open, with the last findings as a comment), keep working the tickets it does not block, and report it.

5. Once a ticket is green, merge its work to the integration branch with a **merger subagent**, and append the ticket's `.loop/test-lock` lines to the integration checkout's `.loop/test-lock` so the locks follow the code.

6. If this changes the **frontier** of available tickets, kick off more **implementer subagents** to work on the new tickets. This allows for maximum concurrency.

7. Once all tickets are complete, call the Skill tool with `blind-review` once more on the whole integration branch, with the spec as the spec source: it catches what no single ticket shows (a requirement no ticket covered, drift between tickets), its Quality and Minimal axes apply the thermo-nuclear rubric and the ponytail ladder to the whole change, and its Behaviour axis drives the app with the repo's `verify-<app>` skill when one exists. Fix every `[P0]`–`[P2]` finding in a single fresh **implementer subagent** that gets the findings and the spec, never an earlier implementer's report, then review again (3 attempts, then report the open findings).

8. If a draft PR exists, rewrite its body (keeping the closing references), comment the blind review's reports on it and mark it ready for review. Otherwise, resolve each ticket the way the issue tracker closes work, and report the integration branch.

9. Clean up all **implementer subagent** worktrees.
