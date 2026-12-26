---
description: Audit the code for slop — junk an LLM added that can be deleted with no change in behaviour. Three independent auditors (ponytail, Goldfish, a web-researched pattern hunt) report read-only; characterization tests are locked green; the confirmed slop is removed; one PR. NOT for fixing bugs (use /fix) or reviewing one change (use blind-review).
argument-hint: [path]
---

Run a slop audit of: $ARGUMENTS (no path → the whole repo)

`/slop-audit` is the **cleanup lane**. **Slop** = code that earns nothing: it can be deleted or collapsed with no change in behaviour. The run is unattended after step 3 and ends in one PR. Nothing is merged.

**Never slop:** validation at trust boundaries, error handling that prevents data loss, security checks, accessibility, anything a test or documented contract depends on.

## Audit (read-only, in parallel)
1. Bootstrap missing `.factory/` files and commit them (loop-kernel §0). `rm -rf .loop && mkdir -p .loop`. Run the full suite once and record the base branch; a red baseline stops the run. `git checkout -b slop-audit/<date>`.
2. Dispatch the three auditors at once, as an **agent team** (three teammates) when agent teams are available, else as three parallel subagents. Each gets only its brief below and the path; none sees another's findings. All are read-only and return rows in one shape:
   `file:line | pattern | the code | why deleting it changes nothing | confidence`
   - **Ponytail:** run the `ponytail:ponytail-review` skill with the whole path as the change (`ponytail:ponytail-audit` if it refuses a non-diff target). Report only its delete, merge or simplify findings.
   - **Goldfish:** run `egm:egm-codebase-details` and `egm:egm-zoom-out` over the path. Report duplicated or reinvented code and anything beyond the scope the code needs. egm not installed → run the `thermo-nuclear-code-quality-review` skill instead and say so in the report.
   - **Hunter:** the brief in "Hunter brief" below, verbatim.

## Confirm
3. Merge the three reports into `.loop/slop.md`: dedupe by `file:line`, keep who reported each row. Dispatch one fresh subagent per ~20 rows to **refute** them: find the caller, test, edge case or history (`git blame`, `git log`) that makes the code load-bearing. Uncertain = refuted. Mark each row `confirmed` or `refuted: <reason>`. Show me the confirmed list with total lines to be removed and wait for my go (or edits). Zero confirmed → report and stop.

## Lock behaviour (tests before any removal)
4. Delegate to `oro-tester`: for every file with a confirmed row, write **characterization tests** that pin today's observable behaviour of the code around the slop, through public interfaces. They must pass on the current code — the reverse of the usual red-first rule, because no behaviour is meant to change. Code that cannot be reached by a test → mark its rows `skipped: untestable`; they are not removed.
5. Commit the tests and lock them (loop-kernel §8): `shasum -a 256 <test files> >> .loop/test-lock; git rev-parse HEAD > .loop/lock-ref`. Write `.loop/goal.md` (end state = every confirmed row removed, behaviour unchanged; done-criteria = the locked tests) and `touch .loop/active`.

## Remove
6. Group confirmed rows by file. Per group, delegate to `oro-coder` with only its rows: delete or collapse exactly those lines, nothing adjacent. One commit per group.
7. After each group: `bash ~/.claude/skills/loop-kernel/factory-check.sh "$(cat .loop/lock-ref)" ""`. Red → `git revert` that group's commit and mark its rows `kept: <failing test>`. A red check means the code was not slop; never edit a test or retry the removal to get green.

## Finish
8. Run `factory-check.sh <base> .loop/goal.md`, then the `blind-review` skill over `git diff <base>...HEAD` with `.loop/slop.md` as the spec. A blocking finding → revert the commits it names, re-run the check. `rm -f .loop/active`.
9. Push and open **one** PR with `gh api` ("Open" in `~/.claude/skills/loop-kernel/github.md`; never `gh pr`). Body, via the `pr` skill: lines removed, a table of removed rows by pattern, then "Not touched" listing every `refuted`, `skipped` and `kept` row with its reason, and what the hunter did not cover. No GitHub access → leave the branch and say so.
10. Finish with `/babysit <PR>`. **Do not merge.**

## Hunter brief

```text
You are running a slop audit of <path>. Read-only: change no files.

Slop = code an LLM added that earns nothing: it can be deleted or collapsed
with no change in behaviour.

1. Build the catalogue first. Search the web widely for write-ups, lint rules
   and threads on "AI slop" / LLM code smells in this repo's languages. Aim for
   40+ distinct patterns, each with a name, a one-line definition, a real
   example and a way to grep for it. Typical families: comments that restate
   the code, try/except that swallows or re-raises unchanged, defensive checks
   for states that cannot happen, wrappers and abstractions with one caller,
   unused options/params/exports, dead fallbacks and compatibility shims,
   duplicated helpers, needless type casts, tests that assert nothing,
   boilerplate docstrings, leftover debug output, stale TODOs.

2. Hunt. Fan out subagents ultracode-style: one per pattern family, and one
   per top-level directory, so every file is read by at least two. Each
   returns findings only, in this shape:
   file:line | pattern | the code | why deleting it changes nothing | confidence

3. Loop step 2 until two rounds in a row find nothing new.

Never report as slop: validation at trust boundaries, error handling that
prevents data loss, security checks, accessibility, anything a test or
documented contract depends on.

Return one list ranked by lines removed. Say which directories or patterns
you did not cover.
```
