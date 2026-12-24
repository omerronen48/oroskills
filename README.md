# oroskills

Claude Code skills and commands that take work from **idea → spec → plan → code → a PR that is ready to merge**. Graphify-first, parallelization-aware, TDD-enforced.

![oroskills flow: pick a door (/oro, /fix, /ship, the chain or /dev), every door opens a PR, /babysit works the review feedback, you decide on the merge](assets/flow.svg)

## At a glance

- **The oro flow:** `/oro` — pick an on-ramp, finish it interactively, then it runs unattended to a PR: `grill-with-docs` → `to-spec` → `to-tickets` → `implement-spec` → `pr` → `retro`.
- **The classic chain (4 skills):** `project-time` → `brainstorming-time` → `writing-plans-time` → `executing-plan-time`.
- **6 commands:** `/oro-help` (what to run when, with a diagram), `/oro` (the front door), `/fix` (bugs, small fixes), `/ship` (one small feature), `/dev` (a whole roadmap), `/babysit` (post-PR loop).
- **Every door ends the same way:** a PR is opened, `/babysit` handles review comments and CI until the PR is quiet, and you get a notification. Nothing is ever merged for you.
- **One shared contract** under all of it (`loop-kernel`): tests written first and locked, blind review, 3 attempts, lessons carried forward.
- **Session defaults:** caveman mode, an emoji statusline, and the ponytail minimal-code plugin.

## Installation

```bash
git clone https://github.com/omerronen48/oroskills.git ~/oroskills
cd ~/oroskills && ./install.sh
```

Flags:

| Flag | Effect |
|---|---|
| _(none)_ | Symlink into `~/.claude/` (global) |
| `--project` | Symlink into `./.claude/` (project-scoped) |
| `--copy` | Copy files instead of symlinking |
| `--force` | Overwrite same-named skills/agents (and an existing statusline) |
| `--refresh` | Re-link new files + re-copy hook scripts (skips statusline); used by the post-merge hook |
| `--uninstall` | Remove everything `install.sh` added (skills, agents, commands, hooks, statusline); the ponytail plugin is left as-is |

What it installs: skills → `~/.claude/skills/`, `oro-*` pipeline agents → `~/.claude/agents/`, the `/oro` `/oro-help` `/ship` `/fix` `/dev` `/babysit` commands → `~/.claude/commands/`, the caveman + statusline session hooks, and the ponytail plugin. Project install swaps `~/.claude/` for `<project>/.claude/`.

- **Changes apply live** — symlinked files take effect with no reinstall. A `post-merge` git hook re-runs `install.sh --refresh` on every `git pull` to wire newly-added files (skips statusline; won't clobber a non-oroskills hook).
- Verify: `ls ~/.claude/skills/` and `ls ~/.claude/commands/`, then restart Claude Code.

### Caveman mode (on by default)

- A `SessionStart` hook turns caveman mode on each session — compressed replies, full technical accuracy.
- Say "stop caveman" / "normal mode" to drop it for a session.
- The hook script is **copied** to `~/.claude/caveman-hook.sh`, so moving/deleting the repo won't break it. Idempotent; remove via the `SessionStart` entry in `settings.json`.

### Statusline

Emoji bar installed and wired into `settings.json`:

```
📁 ~/project  🌿 main · 🤖 Opus 4.8 · 🦴 caveman · 🧠 42% ctx · ⏳ 18% 5h · 📅 63% 7d · 💰 $4.05 · 🕐 07:11
```

- `caveman-state.sh` drives the caveman chip (`🦴` on / `💤` off), tracked per session.
- **Never clobbered:** an existing statusline is left alone; you get `skills/caveman/statusline-snippet.sh` to paste the chip yourself. `--force` replaces it.

### Ponytail

[ponytail](https://github.com/DietrichGebert/ponytail) — a "lazy senior dev" plugin enforcing minimal code (YAGNI, stdlib first). Installed via the Claude Code plugin CLI (not vendored; self-updates with `claude plugin update ponytail`).

- Activates at mode `full`; adjust with `/ponytail lite|full|ultra|off`, audit with `/ponytail-review` / `/ponytail-audit`.
- The coding skills reference ponytail's ladder, so subagents apply it even without the session hook.

## Skills

| Skill | What it does |
|---|---|
| **project-time** | Project idea → technical roadmap with milestones. One-question-at-a-time interview; locks architecture/stack/scope/non-functionals up front. |
| **brainstorming-time** | Idea (or one milestone) → reviewable spec. Graphify context, then a mind map + written spec approved in one gate. |
| **writing-plans-time** | Approved spec → plan with a File Edit Manifest and tasks grouped into parallel waves. |
| **executing-plan-time** | Approved plan → code. Worktree, parallel waves, tests-first TDD, per-task review, PR, post-PR verification, then `/babysit`. |
| **caveman** | Compressed comms mode (~75% fewer tokens, full accuracy). Trigger "caveman mode" / `/caveman`, or on by default. From [mattpocock/skills](https://github.com/mattpocock/skills/blob/main/skills/productivity/caveman/SKILL.md). |

- **The chain:** project-time → brainstorming-time → writing-plans-time → executing-plan-time. Don't skip stages; each hands off to the next.
- Non-trivial specs get an optional Goldfish review (`egm:egm-synthesizer`, egm plugin) in `brainstorming-time` before the user gate; skipped if egm is not installed.
- `project-time` is optional — only for a new project/large initiative. Single feature in an existing repo: start at `brainstorming-time`.
- With Claude Code's Code Mode on, the chain skills batch their read-only research into one script; with the `Workflow` tool, `executing-plan-time` runs each parallel wave as one workflow script.
- Auto-trigger from their descriptions, or invoke explicitly (`Use writing-plans-time on <spec file>.`).

## The oro flow

![/oro flow: pick one of five on-ramps (idea, new multi-phase project, foggy effort, unknown bug, or incoming issues), confirm once at 'say go', then run unattended through isolated oro-spec-executor(s) to single or parallel stacked PR(s), /babysit, and retro](assets/oro-flow.svg)

Skills imported from [mattpocock/skills](https://github.com/mattpocock/skills) (MIT, see `THIRD-PARTY-NOTICES.md`), wired to the loop kernel. `/oro` runs them end to end; each also works on its own.

Run `/setup-oro-skills` once per repo first: it records the issue tracker (GitHub, GitLab or local files under `.scratch/`), the triage labels and where `GLOSSARY.md` and ADRs live, then generates and commits a `verify-<app>` skill that later reviews use to drive the app.

### Which `/oro` on-ramp should I pick?

![/oro flows and skills map: compares all five /oro flows (Single Feature, New Project Multi-Phase, Unknown Bug, Incoming Issues, Foggy Wayfinder) across Interactive, Say Go, Plan, Build + Verify, Ship + Sync, and Finish with every skill and agent named](assets/oro-all-flows-skills.svg)

| You have… | On-ramp branch | Interactive phase | Unattended output |
|---|---|---|---|
| **One feature or clear idea** | `grill-with-docs` | Sharpens the idea; updates `GLOSSARY.md` + ADRs (optional `prototype` detour) | 1 spec → tickets → isolated `oro-spec-executor` → **1 PR** |
| **A new project or multi-phase build** (want **one** intense grill for all phases) | `project-time` + `grilling` + `domain-modeling` *(no-defer mode)* | 2-stage batched-frontier `grilling` settling macro architecture **and** every milestone's irreversible decisions, `GLOSSARY.md`, ADRs, and owned modules (optional `prototype`) | Phase DAG + shared context map → per phase: `to-spec` → `to-tickets` → `implement-spec` in parallel worktrees (when disjoint) → **1 stacked PR per phase** |
| **A huge effort wrapped in fog** (too unclear to even slice phases yet) | `wayfinder` | Charts a map of decision tickets; resolves **1 decision per session** until fog clears | Once map is clear: `domain-modeling` → spec → tickets → **PR** |
| **A bug whose cause is unknown** | `diagnosing-bugs` | Builds a tight red loop + root-cause diagnosis (optional Agent Team for competing hypotheses) | Skips spec/tickets → `fix/<slug>` locked regression test + fix → **1 PR** |
| **Incoming issues or external PRs** | `triage` | Categorizes queue, verifies claims, writes `ready-for-agent` briefs; you pick which to build | Skips `to-spec` → builds picked issues → **1 PR** |

| Skill | What it does (also usable standalone) |
|---|---|
| **grill-with-docs** | Interviews you until the idea is sharp; writes `GLOSSARY.md` and ADRs as it goes. `grill-me` is the same without the docs; `grilling` is the primitive both run. |
| **project-time** | Project idea → technical roadmap with milestones, dependencies, and owned modules. In `/oro` multi-phase (and `/dev --auto`) runs in **no-defer mode** using `grilling` batched frontier rounds (macro + per-milestone) so all irreversible decisions settle in one session. |
| **prototype** | Throwaway code that answers one design question. |
| **to-spec** | The conversation → a spec on the tracker. No interview. |
| **to-tickets** | Spec → thin end-to-end tickets with blocking links. |
| **implement** | Builds one ticket or a small job in this session. |
| **implement-spec** | Builds a whole spec: shared `sonnet` explorer, Graphify overlap gate, `Workflow` script (or optional Builder Team) frontier in parallel worktrees, one integration branch. |
| **tdd** | **Changed:** `oro-tester` writes each slice's tests, they are hash-locked, the coder makes them pass and cannot edit them. |
| **blind-review** | **New:** Fresh held-out reviewers seeing only the spec and diff, tagging `[P0]`–`[P3]`. `sonnet` on Standards + Minimal (`ponytail`); `opus` on Spec + Quality (`thermo-nuclear`) + Behaviour (`verify-<app>`). Optional Review Team reconciles Quality vs. Minimal clashes. Replaces `code-review`. |
| **create-verification-skill** | From [cursor/plugins](https://github.com/cursor/plugins) pstack (Lauren Tan). Generates a project-local `.claude/skills/verify-<app>/` skill: launch, doctor, drive, evidence, cleanup, plus a feature map. Run by `setup-oro-skills`. `maintain-verification-skill` keeps it honest as the app changes. |
| **thermo-nuclear-code-quality-review** | From cursor/plugins Thermos (Cursor). A very strict maintainability review: structural simplification, the 1,000-line file rule, no spaghetti growth. Used as the Quality axis of `blind-review`; also works on its own. |
| **pr** | Shapes the PR body. |
| **retro** | **Changed:** also reads the kernel's findings, lessons, run history and human PR comments, and reuses the distiller's proposals. |
| **wayfinder** | On-ramp: plans a foggy effort too big for one session as a map of decision tickets (1 decision per session). |
| **diagnosing-bugs** | On-ramp: builds a loop that goes red on the bug, then finds the cause (optional Agent Team for competing hypotheses). |
| **triage** | On-ramp: moves incoming issues and external PRs to agent-ready briefs. |
| **improve-codebase-architecture**, **codebase-design**, **domain-modeling** | Codebase health: find modules to deepen, design their interfaces, keep the glossary and ADRs. |
| **bootstrap-domain-docs** | **New:** backfills `GLOSSARY.md` and ADRs for an existing codebase: scans the code for candidate terms and decisions, then runs `grill-with-docs` so you confirm each one. |
| **wait-what**, **to-questionnaire**, **wizard**, **research**, **handoff**, **writing-for-agents** | Helpers. |

### `/oro` — pick an on-ramp, get PR(s)

1. **Pick the on-ramp** from the 5-option menu: single feature (`grill-with-docs`), new multi-phase project (`project-time` + `grilling` + `domain-modeling`), huge unclear fog (`wayfinder`), unknown bug (`diagnosing-bugs`), or incoming issues (`triage`).
2. **Run it with you.** Interactive. `wayfinder` resolves one decision per session; `project-time` runs in **no-defer mode** (2-stage batched `grilling`) so you only get grilled once for the whole roadmap.
3. **Say go.** Last question — everything after is unattended.
4. **Plan & Execute (isolated):**
   - **Single-spec / bug / triage lane:** `to-spec` → `to-tickets` (bug skips planning) → frozen `.loop/goal.md` + `oro-critic` → `oro-spec-executor` runs `implement-spec` and full `factory-check.sh` Verify in an isolated context (per ticket: `oro-tester` locked tests → `oro-implementer` `sonnet`→`opus` → `test-guard.sh` → non-blocking `blind-review`, 3 attempts) → docs sync (`GLOSSARY.md`/ADRs) → Distill → push (pre-push hook enforces `.factory/checks`) & open PR → **immediate initial report**.
   - **Multi-phase project lane:** publishes a phase DAG on the tracker + 1× shared `.loop/context-map.md`, then works the phase frontier in waves — dispatching parallel `oro-spec-executor`s in isolated worktrees when sibling phases own disjoint modules (serializing when overlapping or fanning in). Each phase runs the full `to-spec` → `to-tickets` → `oro-critic` → `implement-spec` → Verify → docs sync chain against the live codebase, opens its own **stacked PR** targeting its parent phase's branch, and reports immediately; parked phases don't block unblocked sibling phases; `/babysit --once` ticks open PRs between waves; Distill runs once at the end.
5. **Wrap up:** full `/babysit <PR ...>` until CI and bots are quiet, then `retro`, then final wrap-up (all PRs in merge order, parked items, proposals). **Never merges.**

Re-running `/oro <spec or roadmap ref>` skips completed tickets/phases (including phases with an open green `pr-open` PR) and builds only the remaining open frontier. Flags: `--climb` adds the final hill-climb; `--team` flips from default isolated `oro-spec-executor` subagents into lead-owned Agent Team mode (requires interactive session + `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1`; runs one phase at a time with Builder/Review Teams).

Not sure which to run? `/oro-help` prints a flow diagram and when to use each command and skill; `/oro-help <name>` shows one item. The flow test fails if a shipped skill or command is missing from it.

## Pipelines

### Which door?

| Situation | Door | Why this door |
|---|---|---|
| Trivial edit (rename, typo, one-liner) | none — just ask | Fastest; no ceremony needed |
| Known bug, or punch-list of small fixes | `/fix` | Repro-test-first, stacked branch per fix, full-suite regression guard |
| One small self-contained feature (no saved spec) | `/ship` | Deliberate fast lane: planner → locked tester → coder → reviewer, no worktree |
| Single feature, unknown bug, incoming issues, foggy effort, **or new multi-phase project (preferred)** | `/oro` | 5 on-ramps, tracker specs/tickets, `GLOSSARY.md`/ADRs, isolated `oro-spec-executor`, 5-axis `blind-review`, parallel/stacked phase PRs, `retro` |
| Feature where you want manual control between spec, plan, and execute | chain: `brainstorming-time` → `writing-plans-time` → `executing-plan-time` | Explicit human gates between spec, wave plan, and worktree execution |
| Headless cron / overnight unattended roadmap with `--design` mockups & auto-resume | `/dev --auto` | Runs the classic chain via `claude -p` with cron dead-man's resume guard (`dev-resume-guard.sh`) |
| Open PR has red CI / review comments | `/babysit` (runs automatically after every pipeline PR) | Loops until bots are quiet + CI green: fix-and-push or push back, then notifies you |

Every door stops before merge — a human merges, always. Every PR a pipeline opens is then handed to `/babysit`, which works the review feedback until the PR is quiet and notifies you for that decision.

### `/ship` — single feature, one sitting

`/ship <feature request>` runs four subagents over a shared `.pipeline/` folder:

| Agent | Model | Stage |
|---|---|---|
| **oro-planner** | opus | Request → `.pipeline/spec.md` (paths, signatures, edge cases; flags `OPEN QUESTION`) |
| **oro-tester** | sonnet | Writes the acceptance tests **before the code**, shows them red → `.pipeline/test-results.md`; they are then hash-locked. |
| **oro-coder** | sonnet | Makes the locked tests pass → `.pipeline/changes.md`. No scope creep, never edits tests. |
| **oro-reviewer** | opus | Read-only `git diff` review → `VERDICT: SHIP / NEEDS WORK / BLOCK` |

- Runs in order, pausing on open questions or test failures, **never merges** — on a SHIP verdict it pushes, opens the PR and hands it to `/babysit`.
- ⚠️ Deliberate fast lane: **no worktree, no graphify** — but tests are written first and locked. For multi-phase work use `/dev`.

### `/fix` — bugs + batches of small fixes

`/fix <bug or blurb of small changes>` decomposes the blurb into an ordered mini-roadmap (`.fix/roadmap.md`), then ships each fix **lean**: `oro-tester` (failing test first) → `oro-coder` (no planner; roadmap entry is the spec), with one `oro-reviewer` pass at the end.

- **Regression guard:** full test suite runs after every fix, so a later fix can't silently break an earlier one (a single fix is not re-run at the end).
- **Single-bug mode:** a blurb that is one bug runs the loop once with repro-first discipline — failing test → fix → pass; no critic, no roadmap gate.
- Each fix lands on its own stacked branch (`fix/N-<slug>`). Any red **halts** the loop; nothing merges. When all fixes ship green it opens one stacked PR per fix and hands them to `/babysit`.

### `/babysit` — post-PR loop

`/babysit [PR ...]` is the last step of every pipeline that opens a PR (and can be run by hand on any PR). Unattended, it loops over new review comments from anyone — humans and bots such as CodeRabbit — plus failing CI checks and conflicts. For each item it thinks first, then either fixes it (one commit per item, test-first for behavior changes), replies with a reasoned push-back, or parks it for you.

- Wakes on PR events in Claude cloud sessions; polls every 5 minutes elsewhere. `--once` runs a single tick.
- Replies on every thread and resolves the ones it fixed. Posts `@coderabbitai review` only when CodeRabbit skipped a re-review for 10 minutes after a fix push.
- Parks (never acts on): requests reaching outside the PR (secrets, CI config, unrelated files, scope), a point it already pushed back on once, anything needing a force-push, ambiguous comments.
- Done = no unhandled comments, CI green, bots quiet on the head commit → push notification + PR summary comment for your merge decision. Never merges.

### `/dev` — continuous chain loop

`/dev "<idea>"` wraps the full chain across a multi-phase roadmap in one resumable command:

1. Builds the roadmap once (project-time), seeding `.dev/memory/` (`goals.md`, `decisions.md`, `lessons.md`, `glossary.md`, `progress.md`).
2. Per phase: brainstorm + plan interactively, then dispatch an **oro-phase-executor** subagent that runs `executing-plan-time` unattended.
3. Auto-advances, logging decisions to `.dev/memory/decisions.md`. Resumable from `progress.md`.

Flags:

| Flag | Effect |
|---|---|
| `--auto` | Unattended: decide from roadmap + memory instead of asking. Reversible forks auto-decide (`[auto]`); irreversible ones **park** to `escalations.md`, mark the phase `blocked`, and **halt**. Never merges. |
| `--climb` | Force the final hill-climb on a small diff (also `/ship`, `/fix`). |
| `--design <ref>` | Resolve a design source at bootstrap → `.dev/memory/design.md`. `<ref>` is a DesignSync UUID or a mockups folder path. |
| `--import <path>` | Seed the roadmap from an existing markdown roadmap file instead of interviewing. |
| `--force` | With `--import`: overwrite existing roadmap phases. |

- Plain `/dev` keeps interactive per-phase gates.
- **Scheduling:** run locally on a timer (needs the real repo/worktrees/graphify/tests) — a cron line firing `claude -p '/dev --auto'`, or `/loop` / ScheduleWakeup in-session. Use `pipelines/dev-pipeline/no-merge-settings.json` as the no-merge backstop. Operator steps: `pipelines/dev-pipeline/RUNBOOK-autonomous-dev.md`.

`--auto` runs are guarded by a **dead-man's switch**: a cron-invoked `~/.claude/dev-resume-guard.sh` relaunches a run that died mid-roadmap (usage limit, crash) once the exhausted window resets — the weekly limit takes precedence over the 5-hour one (reset times from the statusline's `oro-usage.json` snapshot). Armed at `--auto` start, disarmed on every orderly ending; `progress.md` makes relaunches idempotent.

## Loop kernel

Every pipeline (`/oro`, `/dev`, `/ship`, `/fix`) runs on one shared loop contract, `skills/loop-kernel`:

- **Objective:** `.loop/goal.md` holds the end state, done-criteria as commands, and a rubric. It is frozen once coding starts.
- **Metric:** per `/dev` task only test-guard plus the task's own tests run; otherwise one command, `factory-check.sh`, runs the project's `.factory/checks`, the goal's done-criteria and `test-guard.sh` (which fails on new skips/xfails, deleted assertions, a drop in test count, test edits outside the manifest, or removed factory checks). Every failure ends in a `→ fix:` line: the error is the prompt.
- **Verifier:** reviewers are fresh and blind. They see the goal and the diff, never the author's report.
- **Optimizer:** 3 attempts per task, then escalate. UI diffs, diffs of 50+ lines and `--climb` runs end with a hill-climb: 3 blind `oro-judge`s, at most 2 rounds, stop at 8.5 or when the gain is below 0.5, keep the best result. Small non-UI diffs skip it (no judges).
- **Durability:** when a run produced findings or corrections (clean runs skip it), `oro-distiller` writes `.dev/memory/lessons.md` with a `seen` counter. A pattern seen twice becomes a proposed skill diff in `.loop/proposals/`, which you approve; a `[reward-hack]` finding becomes a proposal on its first occurrence.
- **Integrity:** tests are written before the code by a different agent (in `/dev` the tests come from the plan and `oro-tester` commits them before the implementer runs), then hash-locked. A PreToolUse hook (matcher `Edit|Write|NotebookEdit`) blocks edits to locked tests and the frozen goal; `test-guard.sh` catches edits made any other way; `mutate-check.sh` proves the tests actually exercise the change (run for non-small or risky diffs). When a test is wrong, the only allowed route is a `TEST-DISPUTE:` that someone else rules on.
- **Pre-code critic:** `oro-critic` checks the goal and spec for gaps before any code is written — in `/ship` and `--auto` runs; skipped for single-bug `/fix` and for `/dev` plans a human already approved.
- **Unattended runs:** a Stop hook keeps `/dev --auto` sessions going until the done-criteria pass (it gives up after 3 blocks).
- **Factory files:** each project gets committed `.factory/checks` (commands that must pass on every change), `.factory/run.md` (launch, logs, smoke, browser via `agent-browser`) and a pre-push hook, created on first run by `/dev`, `/ship` or `/fix`.
- **Outer loop (pre-push):** the hook (`pre-push-hook.sh`) runs `factory-check.sh` on every push — deterministic, no API key, no CI; `executing-plan-time` does not repeat those checks after the push. `mutate-check.sh` stays in-session (kernel §2).
- **Severity:** review findings are tagged `[P0]`–`[P3]`; only P0–P2 (and reward hacks) trigger a retry. A coder may `REJECT:` a P2 with a reason; the next blind reviewer drops or re-raises it.
- **Self-improvement (automatic):** at the end of any run with findings, the distiller reads that run's findings, the run history (`.dev/memory/history.jsonl`, one line per run) and human PR comments recorded by `/babysit` (`.dev/memory/human-feedback.md`); `lessons-for.sh` feeds the resulting lessons to the next coder. Nothing needs to be run by hand.

- **GitHub calls:** every pipeline uses `gh api` (REST), written once in `skills/loop-kernel/github.md`, so the same commands work locally and in Claude Code cloud sessions, where `gh pr` and `gh issue` are blocked.

`.loop/` lives in your project and should be git-ignored.

## Requirements

### graphify (the headline dependency)

Skills are **graphify-first**: they query a codebase knowledge graph (`graphify query`) instead of reading files one at a time, and `executing-plan-time` uses the call-graph to pick parallel-safe tasks. It's a separate tool — the [`graphifyy`](https://pypi.org/project/graphifyy/) package + a `/graphify` skill:

```bash
uv tool install graphifyy          # or: pip install graphifyy
# extras: pip install 'graphifyy[gemini]'  ·  'graphifyy[video]'
```

Run `/graphify` once per repo to build `graphify-out/graph.json`; skills offer to init it if missing; `graphify --update` refreshes it.

- **Degraded mode (without graphify):** every skill falls back to `Read`/`Grep`. Still works, but `executing-plan-time` can't verify call-graph disjointness so it drops to file-level checks and serializes.

### Other

- **git** — `executing-plan-time` always works inside a worktree.
- **jq** — merges the caveman hook into `settings.json`; if missing, the hook is skipped and reported.
- **node** — ponytail's hooks; if missing they no-op until node is available.
- **claude CLI** — required to install ponytail; if missing, ponytail is skipped and the rest proceeds.

## Structure

```
skills/
  project-time/        SKILL.md
  brainstorming-time/  SKILL.md
  writing-plans-time/  SKILL.md  plan-template.md
  executing-plan-time/ SKILL.md
  caveman/             SKILL.md  caveman-hook.sh  caveman-state.sh  statusline-snippet.sh
  blind-review/        SKILL.md                      # new: blind five-axis review (Standards, Spec, Quality, Minimal, Behaviour)
  bootstrap-domain-docs/ SKILL.md                    # new: glossary + ADRs from existing code
  tdd/                 SKILL.md  tests.md  mocking.md  # imported, changed to locked tests
  <26 more flow skills>                              # imported from mattpocock/skills and cursor/plugins, see The oro flow
  loop-kernel/         SKILL.md  goal-template.md  factory-checks-template  factory-run-template.md
                       factory-check.sh  test-guard.sh  mutate-check.sh  lessons-for.sh
                       guard-edits.sh  goal-stop.sh  pre-push-hook.sh      # hooks
                       github.md                                       # the gh api calls every pipeline uses
pipelines/                # agents install namespaced (oro-*) to avoid collisions
  ship-pipeline/
    agents/    oro-planner.md  oro-coder.md  oro-tester.md  oro-reviewer.md
    commands/  ship.md
  fix-pipeline/
    commands/  fix.md          # reuses ship-pipeline's oro-coder/tester/reviewer
  oro-pipeline/
    agents/    oro-spec-executor.md                 # isolates /oro Build + Verify (and parallel multi-phase runs)
    commands/  oro.md          # front door over the flow skills; reuses ship + dev agents
               oro-help.md     # prints the diagram and when to use what
  review-pipeline/
    commands/  babysit.md      # post-PR lane; reuses ship-pipeline's agents
  dev-pipeline/
    agents/    oro-implementer.md  oro-task-reviewer.md  oro-phase-executor.md
               oro-critic.md  oro-judge.md  oro-distiller.md   # loop-kernel agents
    commands/  dev.md
    memory-protocol.md  RUNBOOK-autonomous-dev.md  dev-resume-guard.sh
    no-merge-settings.json    # deny-merge permissions for unattended runs
assets/                   # flow.svg (all doors) + oro-flow.svg (/oro map) + oro-all-flows-skills.svg (skills per flow)
tests/                    # script behavior tests run by .factory/checks (dev/, loop/, oro/)
statusline-command.sh     # emoji bar with the caveman chip
install.sh
LICENSE                   # MIT
THIRD-PARTY-NOTICES.md    # licences for the skills imported from mattpocock/skills and cursor/plugins
.factory/                 # this repo's own checks + run.md (loop-kernel §0)
```

`tests/` are behavior tests, run by `.factory/checks`: each executes a real script (sandbox install, resume guard, no-merge settings, test-guard, factory-check, mutate-check, pre-push hook, guard-edits, goal-stop, lessons-for). `oro/check_oro_flow.sh` checks the flow's wiring: every skill a flow skill calls is shipped, and the lock recipe in `tdd` trips the real guard scripts. Nothing pins the prose of skills, agents or commands, and nothing tests agent behavior.
