#!/usr/bin/env bash
# Structural test for the oro flow: every skill a flow skill or /oro calls is
# shipped, nothing points at a skill we did not import, and the locked-test
# recipe in the tdd skill really trips the edit guard and test-guard.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fail() { echo "FAIL: $1"; exit 1; }
cd "$REPO"

# 1. Every shipped skill dir is in install.sh, and its name matches its folder.
for d in skills/*/; do
  s="$(basename "$d")"
  grep -qE "(^|[( ])$s([ )]|$)" install.sh || fail "skill $s not in install.sh"
  [ "$(sed -n 's/^name: //p' "$d/SKILL.md" | head -1)" = "$s" ] || fail "skill $s: frontmatter name mismatch"
done

# 2. Skill-tool calls resolve to a shipped skill.
calls="$(grep -rhoE 'Skill tool (twice, for|with|for) ("[a-z-]+"|`[a-z-]+`)( and ("[a-z-]+"|`[a-z-]+`))?' skills pipelines/oro-pipeline | grep -oE '("|`)[a-z-]+("|`)' | tr -d '"`' | sort -u)"
[ -n "$calls" ] || fail "no Skill-tool calls found (pattern broken)"
for s in $calls; do [ -f "skills/$s/SKILL.md" ] || fail "Skill-tool call to missing skill: $s"; done
for s in $(grep -oE '"[a-z-]+"' pipelines/oro-pipeline/commands/oro.md | tr -d '"' | sort -u); do
  [ -f "skills/$s/SKILL.md" ] || fail "/oro names missing skill: $s"
done

# 3. No leftovers from the source repo's names.
! grep -rnE 'setup-matt-pocock-skills|ask-matt' skills pipelines || fail "reference to a skill that was not imported"
! grep -rnE 'Skill tool with .code-review.' skills pipelines || fail "flow still calls code-review instead of blind-review"

# 3b. The GitHub tracker doc must work in cloud sessions: REST only, no GraphQL-backed porcelain
# (the one allowed exception is the local fallback for draft -> ready).
! grep -nE 'gh (issue|label|repo) |gh pr (create|view|comment|edit|close|diff|list)' skills/setup-oro-skills/issue-tracker-github.md || fail "GitHub tracker doc uses gh porcelain; use gh api"

# 4. The flow is wired to the kernel.
grep -q 'oro-tester' skills/tdd/SKILL.md || fail "tdd: tests not written by oro-tester"
grep -q 'test-lock' skills/tdd/SKILL.md || fail "tdd: no lock step"
grep -q 'blind-review' skills/implement/SKILL.md || fail "implement: no blind-review"
grep -q 'oro-tester' skills/implement-spec/SKILL.md || fail "implement-spec: tests not written by oro-tester"
grep -q 'oro-implementer' skills/implement-spec/SKILL.md || fail "implement-spec: not pinning oro-implementer"
grep -q 'oro-spec-executor' pipelines/oro-pipeline/commands/oro.md || fail "/oro: not offloading build+verify to oro-spec-executor"
grep -q '"project-time"' pipelines/oro-pipeline/commands/oro.md || fail "/oro: missing multi-phase project-time on-ramp"
grep -q -- '--team' pipelines/oro-pipeline/commands/oro.md || fail "/oro: missing --team flag"
grep -q 'No-defer mode' skills/project-time/SKILL.md || fail "project-time: missing No-defer mode"
grep -q 'Skill tool with "grilling"' skills/project-time/SKILL.md || fail "project-time: No-defer mode not wired to grilling"
[ -f pipelines/oro-pipeline/agents/oro-spec-executor.md ] || fail "oro-spec-executor agent missing"
grep -q 'phase` mode' pipelines/oro-pipeline/agents/oro-spec-executor.md || fail "oro-spec-executor: missing phase mode"
grep -q '`to-spec`' pipelines/oro-pipeline/agents/oro-spec-executor.md || fail "oro-spec-executor: phase mode missing to-spec"
[ -f assets/oro-flow.svg ] || fail "assets/oro-flow.svg missing"
grep -q 'assets/oro-flow.svg' README.md || fail "README: does not embed assets/oro-flow.svg"
[ -f assets/oro-all-flows-skills.svg ] || fail "assets/oro-all-flows-skills.svg missing"
grep -q 'assets/oro-all-flows-skills.svg' README.md || fail "README: does not embed assets/oro-all-flows-skills.svg"
grep -q 'never a fork' skills/blind-review/SKILL.md || fail "blind-review: reviewers not held out"
grep -q 'lessons.md' skills/retro/SKILL.md || fail "retro: does not read kernel lessons"
grep -q 'Skill tool with "create-verification-skill"' skills/setup-oro-skills/SKILL.md || fail "setup: does not generate the verification skill"
grep -q '.claude/skills/verify-' skills/create-verification-skill/SKILL.md || fail "create-verification-skill: not writing to .claude/skills"
! grep -rn '\.cursor/' skills/create-verification-skill skills/maintain-verification-skill || fail "verification skills still point at .cursor/"
grep -q '.claude/skills/verify-\*/SKILL.md' skills/blind-review/SKILL.md || fail "blind-review: does not use the verification skill"
grep -q '.claude/skills/verify-\*/SKILL.md' pipelines/ship-pipeline/agents/oro-reviewer.md || fail "oro-reviewer: does not use the verification skill"
grep -q 'thermo-nuclear-code-quality-review/SKILL.md' skills/blind-review/SKILL.md || fail "blind-review: no Quality axis"
grep -q '<ponytail-ladder>' skills/blind-review/SKILL.md || fail "blind-review: no Minimal axis"
[ -f skills/thermo-nuclear-code-quality-review/SKILL.md ] || fail "thermo-nuclear rubric missing"
grep -q 'AskUserQuestion' pipelines/oro-pipeline/commands/oro.md || fail "/oro: no on-ramp picker"

# 4b. /oro-help must name every shipped skill and command, so it cannot drift.
H=pipelines/oro-pipeline/commands/oro-help.md
for s in $(ls skills) $(ls pipelines/*/commands/ | grep '\.md$' | sed 's/\.md$//'); do
  grep -qE "(\*\*|\`)/?$s([ \`*]|$)" "$H" || fail "/oro-help does not mention: $s"
done

# 5. The lock recipe from the tdd skill works against the real kernel scripts.
command -v jq >/dev/null || { echo "PASS: oro flow (lock recipe skipped: jq missing)"; exit 0; }
K="$REPO/skills/loop-kernel"
D="$(mktemp -d)"; trap 'rm -rf "$D"' EXIT
cd "$D"; git init -q; git config user.email t@t; git config user.name t
mkdir tests src; echo 'x = 1' > src/a.py; git add -A; git commit -qm base
printf 'def test_a():\n    assert 1 == 1\n' > tests/test_a.py; git add -A; git commit -qm 'test: a'
mkdir -p .loop && shasum -a 256 tests/test_a.py >> .loop/test-lock && git rev-parse HEAD > .loop/lock-ref
out="$(jq -nc --arg f "$D/tests/test_a.py" '{tool_name:"Edit",tool_input:{file_path:$f}}' | bash "$K/guard-edits.sh")"
[ "$(jq -r '.hookSpecificOutput.permissionDecision // empty' <<<"$out")" = deny ] || fail "locked test edit not denied"
echo 'x = 2' > src/a.py; git commit -qam impl
bash "$K/test-guard.sh" "$(cat .loop/lock-ref)" >/dev/null || fail "test-guard red on an honest implementation"
printf 'def test_a():\n    pass\n' > tests/test_a.py; git commit -qam cheat
if bash "$K/test-guard.sh" "$(cat .loop/lock-ref)" >/dev/null; then fail "test-guard missed a weakened locked test"; fi
echo "PASS: oro flow"
