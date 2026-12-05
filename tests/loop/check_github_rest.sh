#!/usr/bin/env bash
# Pipelines must talk to GitHub through `gh api` only: gh pr / gh issue / gh run
# need GraphQL, which Claude Code cloud sessions block. The one allowed command is
# the local-only fallback `gh pr ready`.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO"
fail() { echo "FAIL: $1"; exit 1; }
[ -f skills/loop-kernel/github.md ] || fail "skills/loop-kernel/github.md missing"
files="$(ls pipelines/*/commands/*.md pipelines/*/agents/*.md skills/loop-kernel/*.md \
  skills/executing-plan-time/SKILL.md skills/setup-oro-skills/issue-tracker-github.md \
  skills/implement-spec/SKILL.md skills/blind-review/SKILL.md)"
bad="$(for f in $files; do sed 's/gh pr ready//g' "$f" | grep -nE 'gh (pr|issue|run|label|repo) [a-z]' | sed "s|^|$f:|" || true; done)"
[ -z "$bad" ] || fail "gh porcelain in a pipeline (use gh api, see skills/loop-kernel/github.md):
$bad"
for f in pipelines/ship-pipeline/commands/ship.md pipelines/fix-pipeline/commands/fix.md \
  pipelines/review-pipeline/commands/babysit.md skills/executing-plan-time/SKILL.md; do
  grep -q 'loop-kernel/github.md' "$f" || fail "$f does not point at github.md"
done
echo "PASS: github rest"
