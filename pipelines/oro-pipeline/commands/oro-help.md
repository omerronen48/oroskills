---
description: Show how to run the oroskills commands and skills — a flow diagram and when to use what. Prints only; runs nothing.
argument-hint: [skill or command name]
---

Show the oroskills help. Arguments: $ARGUMENTS

Rules:
- Print only. Do not run a command, call a skill, read the repo or change anything.
- No arguments → print everything between the `<help>` tags below, word for word, with its formatting. Do not shorten, reorder or rephrase it (caveman mode does not apply to this output).
- Arguments name a command or skill → print only that item's bullet from the help, then the bullets of the items it names as next steps. If nothing matches, say so and print the "Start here" section.

<help>

# oroskills help

```
 YOU HAVE                 RUN                 WHAT HAPPENS
 ───────────────────────  ──────────────────  ─────────────────────────────────
 a typo / one-liner       just ask            done directly, no pipeline
 a known bug / fixes      /fix                failing test → fix → review ───┐
 one small feature        /ship               plan → tests → code → review ──┤
 feature / project / bug  /oro                see the /oro flow below ───────┤
 headless cron roadmap    /dev --auto         classic chain + resume guard ──┤
                                                                             ▼
                                              PR(s) opened → /babysit → 🔔 you merge

 /oro flow (preferred front door)
 ┌─ pick an on-ramp (interactive) ───────────────────────────────────────────┐
 │  one feature     → grill-with-docs          1 spec → 1 PR                 │
 │  new project     → project-time + domain    1 big grill → stacked PRs     │
 │  foggy & huge    → wayfinder                1 decision/session → map      │
 │  unknown bug     → diagnosing-bugs          red loop (+ opt. Team) → 1 PR │
 │  incoming issues → triage                   briefs → pick ready → 1 PR    │
 └──────────────────────────────┬────────────────────────────────────────────┘
                                ▼  you say "go" — unattended from here
   Single-spec / bug:  to-spec → to-tickets → oro-spec-executor → PR + report
   Multi-phase:        phase DAG + shared context map → parallel worktrees
                       (1 oro-spec-executor per disjoint phase → stacked PRs)
                       per ticket: oro-tester (locked) → sonnet coder → blind-review
                                │
                                ▼
                       /babysit <PR ...> → retro  (never merges)
```

## Start here

- **Just ask** — a typo, a one-liner, a config tweak, a question.
- **`/fix [--climb] <bug or list of small fixes>`** — one known bug, or a punch-list of small fixes. Repro test first; one stacked branch per fix.
- **`/ship [--climb] <feature request>`** — one small, self-contained feature in one sitting. Fast lane; no worktree, no saved spec.
- **`/oro [--climb] [--team] [idea, project, bug, map, roadmap or issue]`** — the preferred front door for single features, new multi-phase projects (one big upfront grill → parallel/stacked PRs), foggy efforts, unknown bugs, or incoming issues. Pick an on-ramp, finish it, say go once, and it runs unattended to PR(s).
- **`/dev [--auto] [--climb] [--design <ref>] [--import <roadmap>] <project direction>`** — classic chain roadmap loop; pick this over `/oro` multi-phase when you need headless cron `--auto` with the dead-man's resume guard or `--design` mockups.
- **`/babysit [<PR> ...] [--once]`** — works review comments, failing CI and conflicts on a PR until it is quiet, then notifies you. Every pipeline ends with it. Never merges.
- **`/oro-help [name]`** — this page, or one item of it.

`--climb` adds a final hill-climb by three blind judges. `--team` flips `/oro` from isolated `oro-spec-executor` subagents into lead-owned Agent Team mode (interactive + `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1`).

## Once per repo

- **`/setup-oro-skills`** — run first. Records the issue tracker (GitHub issues or local files), triage labels and where the glossary and ADRs live, then generates and commits a `verify-<app>` skill.
- **`/bootstrap-domain-docs`** — an existing codebase with no `GLOSSARY.md` or ADRs: scans the code for terms and decisions, then grills you to confirm each.
- **`/create-verification-skill`** — generates the `verify-<app>` skill on its own (setup already runs it).
- **`/maintain-verification-skill`** — re-checks that skill and its feature map after the app has changed.

## /oro on-ramps (also usable on their own)

- **`/grill-with-docs`** — one feature or idea (1 spec → 1 PR). Interviews you until sharp; writes glossary terms and ADRs as it goes. Next: `/to-spec`.
- **`project-time`** — new project or multi-phase build (1 intense 2-stage `grilling` session → stacked PR per phase). In `/oro` runs in no-defer mode with `grilling` + `domain-modeling` so macro and per-milestone irreversible decisions settle up front.
- **`/wayfinder`** — huge effort still wrapped in fog (too unclear to slice phases yet). Builds a map of decision tickets and resolves one per session. Next: `/to-spec` once the map is clear.
- **`/diagnosing-bugs`** — a hard bug with an unknown cause. Builds one command that goes red on the bug, then finds the cause (optional Agent Team for competing hypotheses). For a bug you already understand, use `/fix`.
- **`/triage`** — issues or external PRs other people opened. Sorts them and writes agent-ready briefs. Next: `/implement`.
- **`/prototype`** — a design question you cannot settle by talking (a state model, a UI you need to see). Throwaway code.

## The build steps (run for you by /oro)

- **`/to-spec`** — turns the conversation into a spec on the tracker. No interview. Next: `/to-tickets`.
- **`/to-tickets`** — splits a spec into thin end-to-end tickets with blocking links. Next: `/implement-spec`.
- **`/implement`** — builds one ticket, or a small job, in this session.
- **`/implement-spec`** — builds a whole spec: shared explorer, Graphify overlap gate, `Workflow` (or optional Builder Team) in parallel worktrees, one integration branch.
- **`tdd`** — a separate agent writes each slice's tests, they are locked, the coder makes them pass. Used by both implement skills.
- **`blind-review`** — fresh reviewers that see only the spec and the diff. Five axes: Standards, Spec, Quality, Minimal, Behaviour (optional Review Team reconciles Quality vs. Minimal). Use it on any branch or PR.
- **`/thermo-nuclear-code-quality-review`** — the very strict maintainability rubric behind the Quality axis; run it alone for a harsh structural review.
- **`pr`** — shapes the PR body. Claude uses it whenever it writes a PR.
- **`/retro`** — after a build: reads the session and the run's findings and lessons, and suggests fixes to checks and standards.

## The classic chain (behind /dev, or run by hand)

- **`project-time`** — a project-sized idea → a roadmap with milestones.
- **`brainstorming-time`** — an idea or one milestone → a spec with a mind map.
- **`writing-plans-time`** — an approved spec → a plan with a File Edit Manifest and parallel waves.
- **`executing-plan-time`** — an approved plan → code, in a worktree, to a PR.

## Codebase upkeep

- **`/improve-codebase-architecture`** — scans for modules worth deepening and reports them; you pick one to design.
- **`codebase-design`** — vocabulary for a module's shape (interface, depth, seam). Use when designing an interface.
- **`domain-modeling`** — sharpen a fuzzy or overloaded term, or record a hard-to-reverse decision as an ADR.

## Helpers

- **`/wait-what`** — the last message did not land; get it re-explained plainly.
- **`/grill-me`** — the same interview as `/grill-with-docs`, with no repo and nothing saved.
- **`grilling`** — the interview itself, with no wrapper.
- **`/to-questionnaire`** — the answer is in someone else's head; writes them a questionnaire.
- **`/wizard`** — steps only you can do (credentials, dashboards, CI secrets): generates a script that walks you through them.
- **`research`** — a background agent reads primary sources and leaves a cited file in the repo.
- **`/handoff`** — writes a summary file for a new directory, tool or colleague.
- **`writing-for-agents`** — how to write skills, `CLAUDE.md` and `AGENTS.md`.
- **`/caveman`** — terse replies; on by default. "stop caveman" turns it off.

## Under everything

- **`loop-kernel`** — not run directly. The shared contract every pipeline uses: locked tests, blind review, 3 attempts per task, lessons carried forward. Its `github.md` holds the `gh api` calls.

Names shown with `/` are the ones you normally type. Any skill can be typed with a leading `/`; those shown without one are usually loaded by Claude when the work calls for it.

</help>
