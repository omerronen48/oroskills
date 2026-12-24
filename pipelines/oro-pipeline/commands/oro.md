---
description: One front door for non-trivial work — pick an on-ramp (idea, huge unclear effort, bug, incoming issues), finish it interactively, then it runs unattended to a PR: spec → tickets → locked-test build → blind review → docs sync → PR → /babysit → retro. NOT for a trivial edit (just ask) or a known punch-list of small fixes (use /fix).
argument-hint: [--climb] [idea, bug report, map or issue reference]
---

Run the oro flow for: $ARGUMENTS

`/oro` chains the imported flow skills (`grill-with-docs` → `to-spec` → `to-tickets` → `implement-spec` → `pr` → `retro`) on the `loop-kernel` contract (`~/.claude/skills/loop-kernel/SKILL.md`); section numbers below refer to it. Each stage is a skill: call the Skill tool for it and follow it, with the changes named here. Do not skip a stage. Nothing is ever merged.

## Interactive part

0. **Setup.** If `docs/agents/issue-tracker.md` is missing, call the Skill tool with "setup-oro-skills" first. Wipe stale run state (`rm -rf .loop && mkdir .loop`) and make sure `.loop/` is git-ignored. Bootstrap missing `.factory/` files and commit them (§0). Record the default branch and the base SHA.

1. **Pick the on-ramp.** Ask me with AskUserQuestion, every time, putting the option the arguments point to first:
   - **An idea or feature** → "grill-with-docs".
   - **A huge, unclear effort** (too big for one session) → "wayfinder".
   - **A bug** (cause unknown) → "diagnosing-bugs".
   - **Incoming issues or external PRs** → "triage".

2. **Run the on-ramp with me.** It stays interactive; I answer for myself.
   - **grill-with-docs:** when a question cannot be settled in conversation (a state model, a UI I have to see), offer the "prototype" detour, bridged by "handoff" out and back.
   - **wayfinder:** it never resolves more than one ticket per session. If the map still has open tickets when this session's ticket closes, stop here and tell me to run `/oro` again with the map. When the map is clear, call the Skill tool with "domain-modeling" to record the map's decisions and terms in `GLOSSARY.md` and ADRs, then continue.
   - **diagnosing-bugs:** run it through the diagnosis (a tight loop that goes red, and the cause). Do **not** let it write the fix: the fix is built in step 6 against a locked regression test.
   - **triage:** when the queue is triaged, ask me which `ready-for-agent` issues to build now. Those issues are the spec.

3. **Go.** Ask me once: "Run the rest unattended?" This is the last question. From here on do not ask me anything: a reversible choice is decided and logged as `[auto]` in the final report; an irreversible one parks the ticket it blocks (§4 step 6) and the run carries on with the rest.

## Unattended part

4. **Plan** (skip for the bug path: the diagnosis is the spec, and there is one ticket).
   - Call "to-spec", then "to-tickets", in this same context window. Their "check with the user" and "quiz the user" steps are already answered by step 3: decide, and list the seams and the ticket breakdown in the final report. A triage run skips "to-spec" and runs "to-tickets" only for an issue too big for one ticket.
   - Tickets that only `ready-for-human` work can close are left open and reported, never built.

5. **Goal.** Write `.loop/goal.md` from the spec (§1): end state, at least one Behavior check, a rubric. Run `oro-critic` over the goal, spec and tickets (max 2 rounds; a blocking gap is fixed in the spec or ticket it names). Freeze: `touch .loop/active .loop/auto`.

6. **Build & Verify (isolated context).** Dispatch the `oro-spec-executor` subagent with: mode (`spec` or `bug`), the spec/diagnosis pointer, open tickets, `.loop/goal.md`, default branch, base SHA, and `--climb` if passed. Execution and verification run in that subagent's fresh context so this interactive session stays lean. Await its ≤15-line summary (including `attempts` map and `climb` scores array for step 8). If it returns `FALLBACK_TO_MAIN` (nested `Agent` dispatch unavailable in this harness), run Build & Verify from this main session using `Workflow` scripts or background subagents — never collapse tests, code, and reviews into one context.
   - Inside Build: "implement-spec" (locked tests from `oro-tester` → `oro-implementer` on `sonnet`, escalating to `opus` on attempt 3 → `test-guard.sh` → `blind-review`, 3-attempt cap, lessons from `lessons-for.sh`; bug path runs single-branch `fix/<slug>` with `oro-tester` → `oro-coder` → `blind-review`).
   - Verify runs full `bash ~/.claude/skills/loop-kernel/factory-check.sh <base> .loop/goal.md` (§2) while `.loop/active` is frozen and before Distill/Climb (the pre-push hook remains the outer-loop guard on push), then `mutate-check.sh` (§2 step 3) when its condition holds, and Climb (§5) only when `--climb` was passed.

7. **Docs sync.** Read `git diff <base>..HEAD` on the integration branch against `GLOSSARY.md` and the ADRs (locations in `docs/agents/domain.md`). Call "domain-modeling" for every term the code introduced or renamed and every hard-to-reverse decision made during the build that they do not record. Commit the updates on the same branch: `docs: sync glossary and ADRs`. Nothing to record → no commit.

8. **Distill** (§6): the history line always, with `pipeline` = `oro` (using `attempts` and `climb` from step 6); the distiller only when the run produced findings. Proposals are listed, never applied. Then `rm -f .loop/active .loop/auto`.

9. **PR.** Only when no `[P0]`–`[P2]` finding is open on a built ticket: push the branch (the pre-push hook runs `.factory/checks` + `test-guard.sh`; a blocked push is fixed test-first and retried, never `--no-verify`), write the body with the "pr" skill, and open the PR against the default branch — or mark the draft PR "implement-spec" opened as ready. Use `gh api` as written in `~/.claude/skills/loop-kernel/github.md`, never `gh pr`. The body lists parked tickets and closes the spec and the built tickets. No tracker auth → leave the branch and say so. Nothing built green → no PR.

10. **Initial report (before waiting on babysit).** Immediately after step 9, report to me — and if a PR was opened, post the same as a PR comment: the PR link (or local branch name), tickets built, tickets parked with their last findings, every `[auto]` decision, every `[reward-hack]` finding, the glossary and ADR changes, lessons added, and the distiller's proposals so I don't wait on `/babysit` to review them. If no PR was opened, skip step 11 (`/babysit`).

11. **Babysit.** Run `/babysit <PR>` until the PR is quiet.

12. **Retro.** Call "retro" for this session, telling it the run is unattended: it reads the session and the kernel's records (findings, lessons, history, the human PR comments `/babysit` just recorded, the distiller's proposals), appends its candidates to `.dev/memory/retro.md` and applies none.

13. **Final wrap-up.** Report the `/babysit` outcome and any new `retro` proposals (deduplicated against the distiller proposals already shown in step 10) for me to approve or reject. **Do not merge.**

Re-invoking `/oro` on a spec whose tickets are partly closed builds only the open ones.
