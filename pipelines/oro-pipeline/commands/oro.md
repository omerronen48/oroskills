---
description: One front door for non-trivial work — pick an on-ramp (idea, new multi-phase project, huge unclear effort, bug, incoming issues), finish it interactively, then it runs unattended to PR(s): spec → tickets → locked-test build → blind review → docs sync → PR → /babysit → retro. NOT for a trivial edit (just ask) or a known punch-list of small fixes (use /fix).
argument-hint: [--climb] [--team] [idea, project direction, bug report, map, roadmap or issue reference]
---

Run the oro flow for: $ARGUMENTS

`/oro` chains the flow skills (`grill-with-docs` / `project-time` → `to-spec` → `to-tickets` → `implement-spec` → `pr` → `retro`) on the `loop-kernel` contract (`~/.claude/skills/loop-kernel/SKILL.md`); section numbers below refer to it. Each stage is a skill: call the Skill tool for it and follow it, with the changes named here. Do not skip a stage. Nothing is ever merged.

**Execution mode:** by default, Build + Verify run inside isolated `oro-spec-executor` subagent(s) using `Workflow` scripts and nested subagents (enabling 2-level parallelism across phases and tickets while keeping this session lean). Pass `--team` (requires interactive session + `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1`) to flip into **Agent Team mode**: this main session acts as the Team Lead directly instead of delegating to `oro-spec-executor`, running `implement-spec`'s Builder Team and final Review Team over one phase/spec at a time (sequential phases, peer-coordinating tickets within each phase; `oro-tester`, `test-guard.sh`, and retries stay isolated subagents). Without Agent Teams enabled or in `-p`/headless runs, `--team` falls back silently to default `oro-spec-executor` mode.

## Interactive part

0. **Setup.** If `docs/agents/issue-tracker.md` is missing, call the Skill tool with "setup-oro-skills" first. Wipe stale run state (`rm -rf .loop && mkdir .loop`) and make sure `.loop/` is git-ignored. Bootstrap missing `.factory/` files (and on a brand-new greenfield repo with no test runner yet, scaffold the minimal test-runner config too so `test-guard.sh` does not trip on Phase 1) and commit them (§0). Record the default branch and the base SHA.

1. **Pick the on-ramp.** Ask me with AskUserQuestion, every time, putting the option the arguments point to first (if `$ARGUMENTS` points at an existing multi-phase roadmap or partially built spec, confirm resuming it and skip straight to step 3):
   - **An idea or single feature** (one spec → one PR) → "grill-with-docs".
   - **A new project or multi-phase initiative** (one intense upfront grill → stacked PR per phase, parallel when module-disjoint) → "project-time" + "grilling" + "domain-modeling".
   - **A huge, unclear effort** (wrapped in fog; needs 1 decision per session before planning) → "wayfinder".
   - **A bug** (cause unknown) → "diagnosing-bugs".
   - **Incoming issues or external PRs** → "triage".

2. **Run the on-ramp with me.** It stays interactive; I answer for myself.
   - **grill-with-docs:** when a question cannot be settled in conversation (a state model, a UI I have to see), offer the "prototype" detour, bridged by "handoff" out and back.
   - **project-time (multi-phase):** run "project-time" in **no-defer mode** using "grilling" (batched frontier rounds) + "domain-modeling" inline so this is my **only** grill for all phases: (1) settle stack, architecture, data spine, `GLOSSARY.md`, ADRs, and milestone slicing with `Depends on:` and `Owned modules / paths:`; (2) stress-test every milestone's irreversible decisions, interfaces, and edge cases until the design-tree frontier is empty (offer "prototype" bridged by "handoff" when needed). Iterate until I approve the roadmap once.
   - **wayfinder:** it never resolves more than one ticket per session. If the map still has open tickets when this session's ticket closes, stop here and tell me to run `/oro` again with the map. When the map is clear, call the Skill tool with "domain-modeling" to record the map's decisions and terms in `GLOSSARY.md` and ADRs, then continue.
   - **diagnosing-bugs:** run it through the diagnosis (a tight loop that goes red, and the cause). Do **not** let it write the fix: the fix is built in step 6 against a locked regression test.
   - **triage:** when the queue is triaged, ask me which `ready-for-agent` issues to build now. Those issues are the spec.

3. **Go.** Ask me once: "Run the rest unattended?" This is the last question. From here on do not ask me anything: a reversible choice is decided and logged as `[auto]` in the report; an irreversible one parks the ticket or phase it blocks (§4 step 6) and the run carries on with unblocked work.

## Unattended part

### Single-spec / bug / triage path

4. **Plan** (skip for the bug path: the diagnosis is the spec, and there is one ticket).
   - Call "to-spec", then "to-tickets", in this same context window. Their "check with the user" and "quiz the user" steps are already answered by step 3: decide, and list the seams and the ticket breakdown in the report. A triage run skips "to-spec" and runs "to-tickets" only for an issue too big for one ticket.
   - Tickets that only `ready-for-human` work can close are left open and reported, never built.

5. **Goal.** Write `.loop/goal.md` from the spec (§1): end state, at least one Behavior check, a rubric. Run `oro-critic` over the goal, spec and tickets (max 2 rounds; a blocking gap is fixed in the spec or ticket it names). Freeze: `touch .loop/active .loop/auto`.

6. **Build & Verify (isolated context by default; main lead with `--team`).**
   - **Default (no `--team`):** Dispatch the `oro-spec-executor` subagent with: mode (`spec` or `bug`), the spec/diagnosis pointer, open tickets, `.loop/goal.md`, default branch, base SHA, and `--climb` if passed. Execution and verification run in that subagent's fresh context via `Workflow` scripts and nested subagents so this interactive session stays lean. Await its ≤15-line summary (including `attempts` map and `climb` scores array for step 8). If it returns `FALLBACK_TO_MAIN` (nested `Agent` dispatch unavailable in this harness), run Build & Verify from this main session using `Workflow` scripts or background subagents — never collapse tests, code, and reviews into one context.
   - **With `--team` (interactive + `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1`):** skip `oro-spec-executor` and run Build + Verify directly in this main session as Team Lead:
     - `spec`/`triage` path: run "implement-spec" with its lead-gated Builder Team, **shut down the Builder Team cleanly before Step 7**, then run final `blind-review` (optional Review Team) + Verify; keep `oro-tester`, `test-guard.sh`, and Attempt 2–3 retries as fresh isolated subagents.
     - `bug` path: skip Builder Team; run single-branch `fix/<slug>` (`oro-tester` → `oro-coder` → `test-guard.sh` → `blind-review` with optional Review Team) + Verify.
   - Inside Build: locked tests from `oro-tester` → `oro-implementer` on `sonnet`, escalating to `opus` on attempt 3 → `test-guard.sh` → `blind-review`, 3-attempt cap, lessons from `lessons-for.sh` (bug path runs single-branch `fix/<slug>` with `oro-tester` → `oro-coder` → `blind-review`).
   - Verify runs full `bash ~/.claude/skills/loop-kernel/factory-check.sh <base> .loop/goal.md` (§2) while `.loop/active` is frozen and before Distill/Climb (the pre-push hook remains the outer-loop guard on push), then `mutate-check.sh` (§2 step 3) when its condition holds, and Climb (§5) only when `--climb` was passed.

7. **Docs sync.** Read `git diff <base>..HEAD` on the integration branch against `GLOSSARY.md` and the ADRs (locations in `docs/agents/domain.md`). Call "domain-modeling" for every term the code introduced or renamed and every hard-to-reverse decision made during the build that they do not record. Commit the updates on the same branch: `docs: sync glossary and ADRs`. Nothing to record → no commit.

8. **Distill** (§6): the history line always, with `pipeline` = `oro` (using `attempts` and `climb` from step 6); the distiller only when the run produced findings. Proposals are listed, never applied. Then `rm -f .loop/active .loop/auto`.

9. **PR.** Only when no `[P0]`–`[P2]` finding is open on a built ticket: push the branch (the pre-push hook runs `.factory/checks` + `test-guard.sh`; a blocked push is fixed test-first and retried, never `--no-verify`), write the body with the "pr" skill, and open the PR against the default branch — or mark the draft PR "implement-spec" opened as ready. Use `gh api` as written in `~/.claude/skills/loop-kernel/github.md`, never `gh pr`. The body lists parked tickets and closes the spec and the built tickets. No tracker auth → leave the branch and say so. Nothing built green → no PR.

10. **Initial report (before waiting on babysit).** Immediately after step 9, report to me — and if a PR was opened, post the same as a PR comment: the PR link (or local branch name), tickets built, tickets parked with their last findings, every `[auto]` decision, every `[reward-hack]` finding, the glossary and ADR changes, lessons added, and the distiller's proposals so I don't wait on `/babysit` to review them. If no PR was opened, skip step 11 (`/babysit`).

### Multi-phase project path (replaces steps 4–10 when on-ramp was `project-time`)

M4. **Publish phase DAG & shared context map.** Publish the roadmap as a parent issue (or `.scratch/<project-slug>/roadmap.md` locally) and publish **one `ready-for-agent` milestone issue per phase** in dependency order with native blocking links (carrying Goal, Scope in/out, Already decided, Owned modules/paths, and Definition of done). For non-empty repos, dispatch one `sonnet` exploration subagent once to write `.loop/context-map.md` (shared across all phases so later phases do not re-explore from scratch).

M5. **Phase frontier loop (parallel when disjoint, stacked PR per phase).** Because `/oro` never merges PRs, a phase counts as **done-for-frontier** (unblocking downstream waves and skipped on resume) as soon as its tracker issue is closed **or** it has a green open stacked PR / `phase/<slug>` branch (tag the phase issue `pr-open` or check open PRs for `phase/<slug>`); parked phases stay un-built and keep blocking their dependents. Repeat while unbuilt phases remain whose blocking phases are all done-for-frontier:
   - **Overlap & fan-in gate across sibling phases:** compare `Owned modules / paths` across all phases on the current frontier (plus Graphify call-graph when `graphify-out/graph.json` exists and is fresh). Disjoint sibling phases run **in parallel**; overlapping sibling phases serialize onto a single stack. **Diamond fan-in rule:** if a downstream phase depends on *multiple* unmerged sibling phases (`Depends on: [M2, M3]`), serialize those siblings onto one linear stack (`M1 → M2 → M3 → M4`) — or park the fan-in phase until all but one parent PR is merged — so every stacked PR has a single clean `<base-branch>`.
   - **Isolated worktree per phase:** for each phase in the wave, pick its `<base-branch>` — the default branch for a root phase, or its blocking parent phase's branch (stacked) when that parent PR is still open. Create a dedicated worktree `../<repo>-phase-<slug>` on branch `phase/<slug>` off `<base-branch>` (never mutate the main checkout; each phase worktree owns its own `.loop/` so parallel phases never share lock or goal state).
   - **Dispatch:**
     - **Default (no `--team`):** dispatch one `oro-spec-executor` subagent in `phase` mode per phase in the wave concurrently (2-level parallelism: parallel phases + parallel `Workflow`/subagent tickets inside each), passing: phase milestone pointer, worktree path, `<base-branch>`, shared context map path, and `--climb` if passed. Each executor runs "to-spec" (grounded in the live codebase) → "to-tickets" → `<worktree>/.loop/goal.md` → `oro-critic` → `touch <worktree>/.loop/active` → "implement-spec" (using `phase/<slug>` directly, `no-pr` mode) → full `factory-check.sh <base-branch> <worktree>/.loop/goal.md` + Verify → docs sync ("domain-modeling") → push & open stacked PR targeting `<base-branch>` via `gh api` (using "pr") → writes `<main-checkout>/.loop/findings-<slug>.md` → returns its ≤15-line summary (including `attempts` and `climb`). If an executor returns `FALLBACK_TO_MAIN`, run the phase directly from main using `Workflow`/background subagents.
     - **With `--team` (interactive + `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1`):** run one frontier phase at a time in this main session as Team Lead (respecting Claude Code's 1-team-per-session limit): inside the phase worktree run "to-spec" → "to-tickets" → write `<worktree>/.loop/goal.md` → `oro-critic` → `touch <worktree>/.loop/active` → "implement-spec" (`phase/<slug>`, `no-pr`) with lead-gated Builder Team → **shut down Builder Team cleanly** → final `blind-review` (optional Review Team) → full `factory-check.sh <base-branch> <worktree>/.loop/goal.md` + Verify → docs sync ("domain-modeling") → push & open stacked PR targeting `<base-branch>` → `rm -f <worktree>/.loop/active` and copy `<worktree>/.loop/findings.md` to `<main-checkout>/.loop/findings-<slug>.md` → shut down any remaining team before starting the next phase.
   - **Immediate per-phase drop & failure isolation:** as each phase finishes, tag its phase issue `pr-open` (when a PR opened) and immediately report its PR link, built/parked tickets, and `[auto]` decisions. If a phase parks (irreversible fork or 3-attempt cap), record its last findings, skip phases blocked by it, and **continue building unblocked sibling phases**.
   - **Between waves:** refresh `.loop/context-map.md` by inspecting the **completed phase worktrees' diffs/trees** (never the untouched main checkout, which does not have unmerged phases; if using Graphify, refresh inside a scratch copy or the latest phase worktree without dirtying its branch), run `/babysit <open PRs so far> --once` without blocking, then start the next frontier wave.

M6. **Distill once across the project** (§6): concatenate `<main-checkout>/.loop/findings-*.md` into `.loop/findings.md`, append the history line (`pipeline` = `oro`, combining per-phase `attempts` and `climb` scores), and run `oro-distiller` once over the combined `.loop/findings.md` (if non-empty). Report proposals immediately; never apply them.

### Shared finish (both paths)

11. **Babysit.** If any PR was opened, run `/babysit <PR ...>` across every PR opened by this run until all are quiet. Once `/babysit` completes, remove finished phase worktrees (preserve parked ones for diagnosis).

12. **Retro.** Call "retro" for this session, telling it the run is unattended: it reads the session and the kernel's records (findings, lessons, history, the human PR comments `/babysit` just recorded, the distiller's proposals), appends its candidates to `.dev/memory/retro.md` and applies none.

13. **Final wrap-up.** Report every PR link in merge order (stack order for multi-phase runs), any parked phases/tickets, the `/babysit` outcome, and any new `retro` proposals (deduplicated against the distiller proposals already shown) for me to approve or reject. **Do not merge.**

Re-invoking `/oro` on a spec or multi-phase roadmap skips tickets/phases that are closed or already have a green open stacked PR (`pr-open`) and builds only the remaining open frontier.
