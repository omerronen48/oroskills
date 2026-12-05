# GitHub calls (REST only)

Every pipeline talks to GitHub through `gh api` (the REST API). It works on a local machine and in Claude Code cloud sessions. The `gh pr`, `gh issue` and `gh run` subcommands need GraphQL, which cloud sessions block, so pipelines do not use them.

`gh api` fills `{owner}` and `{repo}` from the current clone; write them literally as shown. Quote any path that contains `?`. For long lists, page with `per_page=100&page=N` until a page comes back empty; do not rely on `--paginate`. Write multi-line bodies to a temporary file and pass them with `-F body=@<file>`.

**GitHub access check** ("no `gh` auth"): `gh api 'repos/{owner}/{repo}' --jq .full_name` must print the repo. Do not use `gh auth status`: in a cloud session it can call a working token invalid.

## Pull requests

- **Open**: push the branch, then `gh api 'repos/{owner}/{repo}/pulls' -f title="..." -f head=<branch> -f base=<base> -F body=@<file> --jq .html_url`. Add `-F draft=true` for a draft.
- **Find the PR for a branch**: `gh api 'repos/{owner}/{repo}/pulls?head={owner}:<branch>&state=open' --jq '.[0].number'`.
- **Read**: `gh api 'repos/{owner}/{repo}/pulls/<n>' --jq '{title, body, head: .head.ref, sha: .head.sha, base: .base.ref, mergeable, mergeable_state, fork: .head.repo.fork}'`. `mergeable` is `null` while GitHub computes it: ask again after a few seconds.
- **Rewrite the body**: `gh api -X PATCH 'repos/{owner}/{repo}/pulls/<n>' -F body=@<file>`.
- **Check out the PR branch**: read `head` as above, then `git fetch origin <head> && git checkout <head>`. A fork PR (`fork: true`) can be fetched read-only with `git fetch origin pull/<n>/head:pr-<n>`; its branch cannot be pushed, so park anything that needs a push.
- **Mark a draft ready**: cloud session `gh api -X POST 'repos/{owner}/{repo}/pulls/<n>/ccr/ready_for_review'`; local machine `gh pr ready <n>` (no plain REST call exists). Try the first; on a 404 use the second.

## Comments and reviews

- **Top-level comment**: `gh api 'repos/{owner}/{repo}/issues/<n>/comments' -F body=@<file>`.
- **Read top-level comments**: `gh api 'repos/{owner}/{repo}/issues/<n>/comments?per_page=100&page=1'`.
- **Read review bodies**: `gh api 'repos/{owner}/{repo}/pulls/<n>/reviews?per_page=100&page=1'`.
- **Read inline review comments**: `gh api 'repos/{owner}/{repo}/pulls/<n>/comments?per_page=100&page=1'` (`in_reply_to_id` links replies to the first comment of a thread).
- **Reply in a review thread**: `gh api 'repos/{owner}/{repo}/pulls/<n>/comments/<comment_id>/replies' -F body=@<file>`.
- **Thread resolved state, and resolving a thread**: plain REST has neither.
  - Cloud session: `gh api 'repos/{owner}/{repo}/pulls/<n>/ccr/review_threads'` to list, `gh api -X POST 'repos/{owner}/{repo}/pulls/<n>/ccr/comments/<comment_id>/resolve'` to resolve. Write owner, repo, number and id out, one call per thread.
  - Local machine (those routes return 404): GraphQL through `gh api graphql`, with the `reviewThreads` field and the `resolveReviewThread` mutation.

## Checks

- **Check runs on the head commit**: `gh api 'repos/{owner}/{repo}/commits/<sha>/check-runs?per_page=100' --jq '.check_runs[] | {id, name, status, conclusion, details_url}'`.
- **Commit statuses** (CI that reports the older way): `gh api 'repos/{owner}/{repo}/commits/<sha>/status' --jq '{state, statuses: [.statuses[] | {context, state, target_url}]}'`. A PR is green only when both this and the check runs are.
- **Why a check failed**, in this order:
  1. its annotations: `gh api 'repos/{owner}/{repo}/check-runs/<id>/annotations'`;
  2. for a GitHub Actions check, the run id is the number after `/actions/runs/` in `details_url`. Failed jobs: `gh api 'repos/{owner}/{repo}/actions/runs/<run_id>/jobs?filter=latest&per_page=100' --jq '.jobs[] | select(.conclusion == "failure") | {id, name}'`; a job's log: `gh api 'repos/{owner}/{repo}/actions/jobs/<job_id>/logs'`;
  3. if the log cannot be fetched, reproduce the check's command locally.
- **Re-run failed jobs**, only where the pipeline allows it: `gh api -X POST 'repos/{owner}/{repo}/actions/runs/<run_id>/rerun-failed-jobs'`.

## Never

`gh api` calls that merge a pull request (`.../pulls/<n>/merge`, auto-merge). No pipeline merges.
