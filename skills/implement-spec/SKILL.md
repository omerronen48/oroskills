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

2. **Shared exploration cache (default for multi-ticket specs).** Before fanning out across multiple tickets, dispatch one `sonnet` **exploration subagent** to map the relevant repo paths, test command, fixture setup, and `exemplar:` files, saving a concise markdown context map outside the repo (or to `.loop/context-map.md`, accessible to all worktrees via absolute path). Pass this pointer to every `oro-tester` and implementer so subagents do not each burn turns rediscovering the repo. Skip for a single trivial ticket.

3. Create the integration branch. If the issue tracker closes work through PRs, or the user asks for one, open a draft PR after the first merge in step 5 (a branch with no commits ahead of main can't open one), marked as closing the spec and tickets.

   **Overlap gate (when Graphify is present).** If `graphify-out/graph.json` exists and is fresh (same freshness check as `executing-plan-time` Phase 1.1), check frontier tickets for overlapping touched files or cross-call edges (Phase 2). When two frontier tickets are likely to edit the same wiring file (router, schema, index export) or symbol, serialize the later ticket behind the earlier one so parallel work does not waste a cycle colliding at merge time.

4. **Frontier execution.** For each ticket on the frontier, in its own worktree on its own branch based on the integration branch, tests come first and from a different agent (see the `tdd` skill, "Who writes the test"):
   - **Workflow script runner (preferred when `Workflow` tool is available and frontier > 1):** run each frontier ticket's full pipeline (`oro-tester` → lock → `oro-implementer` → `test-guard.sh` → `blind-review` on Standards + Spec → capped retry loop) concurrently in **one Workflow script** (same pattern as `executing-plan-time §3.0`) so orchestration stays out of the caller's turns and no ticket's review stalls its siblings.
   - **Per-ticket pipeline (in Workflow script or background dispatches):**
     - dispatch a fresh `oro-tester` subagent (`sonnet`, test-first mode) in that worktree with pointers to the ticket, spec, and exploration context map; it writes the ticket's tests and shows them red;
     - commit the tests and lock them in the worktree: `mkdir -p .loop && shasum -a 256 <test files> >> .loop/test-lock && git rev-parse HEAD > .loop/lock-ref`;
     - only then dispatch a fresh `oro-implementer` subagent (`model: sonnet` for attempts 1–2; escalate to `model: opus` on attempt 3 per loop-kernel §4) in the same worktree, telling it the tests are committed and locked and passing `lessons-for.sh` output plus the context map pointer. It calls the Skill tool with `tdd` as the coder and makes the locked tests pass without touching them. **Do not** merge the integration branch tip inside the implementer — step 5's merger owns integration so `git diff` and `lock-ref` stay clean for review;
     - run `bash ~/.claude/skills/loop-kernel/test-guard.sh "$(cat .loop/lock-ref)"` in the worktree. A violation sends the ticket back to a fresh implementer with the output;
     - call the Skill tool with `blind-review` on the ticket's branch in **non-blocking/background** mode (or inside the ticket's Workflow branch): fixed point = the ticket's branch base, spec source = the ticket, axes = `Standards, Spec` only (the Quality, Minimal and Behaviour axes run once in step 7: structure is judged on the whole change, and parallel worktrees would fight over one running app). A `[P0]`–`[P2]` finding sends the ticket back to a fresh implementer opening with `## Diagnosis`;
     - 3 attempts per ticket in total. After the third, park the ticket (leave it open, with the last findings as a comment), keep working the tickets it does not block, and report it.
   - **Optional Builder Team (coupled interactive specs only):** when `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1` is enabled in an **interactive** session (never `-p` / `--auto`) and a spec has 3–6 tightly coupled vertical slices sharing types or APIs, you may spawn a small **Builder Team** of 2–3 persistent `sonnet` implementer teammates sharing a task list seeded with the tickets' blocking edges, each fenced to its own explicit worktree path. Teammates coordinate shared contracts directly via peer messaging and reuse warm repo context across sequential tickets. **Hard firewall:** `oro-tester` (loop-kernel §8), `test-guard.sh`, `blind-review` (§3), and Attempt 2–3 retries (§4) MUST remain fresh, isolated subagents — never teammates inside the Builder Team.

5. Once a ticket is green, merge its work to the integration branch with a **merger subagent** (`model: sonnet`, or `haiku` for trivial clean fast-forward/no-conflict merges), and append the ticket's `.loop/test-lock` lines to the integration checkout's `.loop/test-lock` so the locks follow the code. Only re-run the touched tests on the integration branch if the merge was non-trivial or resolved a conflict.

6. If this changes the **frontier** of available tickets, kick off more frontier pipelines (or let the Builder Team claim the newly unblocked tasks). This allows for maximum concurrency.

7. Once all tickets are complete, call the Skill tool with `blind-review` once more on the whole integration branch, with the spec as the spec source and axes = **`Spec, Quality, Minimal, Behaviour`** (skip re-running per-ticket Standards unless merge-conflict or cross-ticket fix hunks were introduced, in which case scope Standards to those hunks): it catches cross-ticket gaps and drift between tickets, applies the thermo-nuclear rubric and ponytail ladder to the whole change, and drives the app with `verify-<app>` when one exists. Fix every `[P0]`–`[P2]` finding in a fresh `oro-implementer` subagent (`sonnet`; `opus` on attempt 3) that gets only the findings and the spec — never an earlier implementer's report — then review again (3 attempts, then report the open findings).

8. If a draft PR exists, rewrite its body (keeping the closing references), comment the blind review's reports on it and mark it ready for review. Otherwise, resolve each ticket the way the issue tracker closes work, and report the integration branch.

9. Clean up all **implementer subagent** worktrees.
