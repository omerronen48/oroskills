---
name: blind-review
description: "Blind two-axis review of the changes since a fixed point: Standards (does the code follow this repo's documented coding standards?) and Spec (does the code match what the ticket or spec asked for?). Each axis runs in a fresh subagent that sees only the spec and the diff, never the author's report or conversation, and tags every finding [P0]-[P3]. Use to review a ticket, a branch or a PR before it merges, or when another skill asks for a blind review."
---

Two-axis review of the changes since a fixed point:

- **Standards**: does the code conform to this repo's documented coding standards?
- **Spec**: does the code faithfully implement the originating ticket / spec?

The review is **blind** (loop-kernel §3): the reviewers are held out from the author. Adapted from the `code-review` skill in [mattpocock/skills](https://github.com/mattpocock/skills) (MIT).

## Blind rules

- Each reviewer is a **fresh subagent, never a fork** of the session that wrote the code. Say so when dispatching.
- A reviewer's input is exactly: the spec or ticket, the diff commands and commit list, the standards sources, and raw test or check output. Nothing else.
- **Never** pass the author's report, summary, reasoning or conversation, and never describe the change in your own words in the prompt: you may be the author. Pass pointers and raw output only.
- Reviewers are read-only. They report; they do not edit.

The issue tracker should have been provided to you. If not, tell the user to run `/setup-oro-skills`.

## Process

### 1. Pin the fixed point

Whatever the user said is the fixed point (a commit SHA, branch name, tag, `main`, `HEAD~5`, etc.). If they didn't specify one, ask for it.

The diff is `git diff --merge-base <fixed-point>` plus the untracked files (`git ls-files --others --exclude-standard`). List the commits with `git log <fixed-point>..HEAD --oneline`.

Before going further, confirm the fixed point resolves (`git rev-parse <fixed-point>`) and the diff is non-empty. A bad ref or empty diff should fail here, not inside two parallel sub-agents.

### 2. Identify the spec source

Look for the originating spec, in this order:

1. Issue references in the commit messages (`#123`, `Closes #45`, GitLab `!67`, etc.), fetched via the workflow in the tracker doc.
2. A path the user passed as an argument.
3. A spec file under `docs/`, `specs/`, or `.scratch/` matching the branch name or feature.
4. If nothing is found, ask the user where the spec is. If they say there isn't one, the **Spec** reviewer will skip and report "no spec available".

### 3. Identify the standards sources

Search the repo for every file that documents how code should be written. When `CODING_STANDARDS.md` or `CONTRIBUTING.md` exists, it must be on the list.

On top of whatever the repo documents, the Standards axis always carries the **smell baseline** below: a fixed set of Fowler code smells (_Refactoring_, ch.3) that applies even when a repo documents nothing. Two rules bind it:

- **The repo overrides.** A documented repo standard always wins; where it endorses something the baseline would flag, suppress the smell.
- **Always a judgement call.** Each smell is a labelled heuristic ("possible Feature Envy"), never a hard violation. Like any standard here, skip anything tooling already enforces.

Each smell reads *what it is* → *how to fix*; match it against the diff:

- **Mysterious Name**: a function, variable, or type whose name doesn't reveal what it does or holds. → rename it; if no honest name comes, the design's murky.
- **Duplicated Code**: the same logic shape appears in more than one hunk or file in the change. → extract the shared shape, call it from both.
- **Feature Envy**: a method that reaches into another object's data more than its own. → move the method onto the data it envies.
- **Data Clumps**: the same few fields or params keep travelling together (a type wanting to be born). → bundle them into one type, pass that.
- **Primitive Obsession**: a primitive or string standing in for a domain concept that deserves its own type. → give the concept its own small type.
- **Repeated Switches**: the same `switch`/`if`-cascade on the same type recurs across the change. → replace with polymorphism, or one map both sites share.
- **Shotgun Surgery**: one logical change forces scattered edits across many files in the diff. → gather what changes together into one module.
- **Divergent Change**: one file or module is edited for several unrelated reasons. → split so each module changes for one reason.
- **Speculative Generality**: abstraction, parameters, or hooks added for needs the spec doesn't have. → delete it; inline back until a real need shows.
- **Message Chains**: long `a.b().c().d()` navigation the caller shouldn't depend on. → hide the walk behind one method on the first object.
- **Middle Man**: a class or function that mostly just delegates onward. → cut it, call the real target direct.
- **Refused Bequest**: a subclass or implementer that ignores or overrides most of what it inherits. → drop the inheritance, use composition.

### 4. Spawn both reviewers in parallel

Issue both subagent calls together, in the foreground, under the blind rules above, and aggregate the reports they return.

Both prompts include the severity scale, and the instruction to tag every finding with it:

- `[P0]` broken, unsafe, or a reward hack
- `[P1]` wrong behaviour or a spec miss
- `[P2]` should fix before merge (design, missing edge case, a documented standard breached)
- `[P3]` nit or style. Baseline smells are `[P3]` unless the reviewer can name the concrete harm, then `[P2]`.

Bias toward code that is accepted, not perfect: a `[P3]` never blocks.

**Standards reviewer prompt** should include:

- Both diff commands and the commit list.
- The list of standards-source files you found in step 3, **plus the smell baseline from step 3** pasted in full (the reviewer has no other access to it).
- The brief: "Report, per file/hunk where relevant, (a) every place the diff violates a documented standard: cite the standard (file + the rule); and (b) any baseline smell you spot: name it and quote the hunk. Distinguish hard violations from judgement calls: documented-standard breaches can be hard, but baseline smells are always judgement calls, and a documented repo standard overrides the baseline. Skip anything tooling enforces. Tag every finding [P0]-[P3]. Under 400 words."

**Spec reviewer prompt** should include:

- Both diff commands and the commit list.
- The path or fetched contents of the spec.
- Any raw test or check output you have, and any test-guard `warn:` lines.
- The brief: "Report: (a) requirements the spec asked for that are missing or partial; (b) behaviour in the diff that wasn't asked for (scope creep); (c) requirements that look implemented but where the implementation looks wrong; (d) reward hacks: special-cased test inputs, hard-coded expected outputs, test-environment detection in production code, swallowed errors, the code under test mocked out, edited or weakened tests. A reward hack is [P0], tagged [reward-hack]. Green tests are not the same as correct behaviour. Quote the spec line for each finding. Tag every finding [P0]-[P3]. Under 400 words."

If the spec is missing, skip the Spec reviewer and note this in the final report.

If the author answered an earlier `[P2]` with `REJECT: <finding> — <reason>`, pass only that finding and its reason to the reviewer of that axis. It drops the finding or re-raises it; a re-raised finding is binding.

### 5. Aggregate

Present the two reports under `## Standards` and `## Spec` headings, verbatim or lightly cleaned. Do **not** merge or rerank findings, because the two axes are deliberately separate (see _Why two axes_).

End with:

- a one-line summary: total findings per axis, and the worst issue _within each axis_ (if any). Don't pick a single winner across axes: that's the reranking the separation exists to prevent;
- `VERDICT: SHIP / NEEDS WORK / BLOCK`: any `[P0]` → BLOCK; any `[P1]`–`[P2]` → NEEDS WORK; only `[P3]` → SHIP, with the `[P3]`s listed as deferred.

When `.loop/` exists (a pipeline run), append each finding to `.loop/findings.md` as `- [review] <ticket or branch>: <finding>`, and each `[P3]` as `- [deferred] ...`, so the distiller and `retro` can use them.

## Why two axes

A change can pass one axis and fail the other:

- Code that follows every standard but implements the wrong thing → **Standards pass, Spec fail.**
- Code that does exactly what the issue asked but breaks the project's conventions → **Spec pass, Standards fail.**

Reporting them separately stops one axis from masking the other.
