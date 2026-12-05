# Issue tracker: GitHub

Issues and specs for this repo live as GitHub issues. Use `gh api` (the REST API) for all operations: it works on a local machine and in Claude Code cloud sessions. The `gh issue` and `gh pr` subcommands need GraphQL, which cloud sessions block, so do not use them.

`gh api` fills `{owner}` and `{repo}` from the current clone; write them literally as shown. Wrap paths that contain `?` or `[]` in quotes.

## Conventions

- **Create an issue**: `gh api 'repos/{owner}/{repo}/issues' -f title="..." -F body=@<file> -f 'labels[]=<label>'`. Write multi-line bodies to a temporary file and pass it with `-F body=@<file>`. The response carries both the `number` (what humans see) and the `id` (the database id that sub-issues and blocking need): add `--jq '{number, id}'`.
- **Read an issue**: `gh api 'repos/{owner}/{repo}/issues/<number>' --jq '{number, title, body, labels: [.labels[].name], state}'`, and its comments with `gh api 'repos/{owner}/{repo}/issues/<number>/comments?per_page=100' --jq '[.[].body]'`.
- **List issues**: `gh api 'repos/{owner}/{repo}/issues?state=open&labels=<label>&per_page=100&page=1' --jq '[.[] | select(.pull_request | not) | {number, title, labels: [.labels[].name]}]'`. This endpoint also returns pull requests; the `select` drops them. Page with `page=2`, `page=3` until a page comes back empty; do not rely on `--paginate`.
- **Database id of an issue**: `gh api 'repos/{owner}/{repo}/issues/<number>' --jq .id`. It is _not_ the `#number` or the `node_id`.
- **Make an issue a sub-issue of a parent**: `gh api -X POST 'repos/{owner}/{repo}/issues/<parent>/sub_issues' -F sub_issue_id=<child-db-id>`. Without sub-issues, put `Part of #<parent>` at the top of the child body.
- **Blocking**: GitHub's **native issue dependencies**, the canonical, UI-visible representation. Add an edge with `gh api -X POST 'repos/{owner}/{repo}/issues/<child>/dependencies/blocked_by' -F issue_id=<blocker-db-id>`. Where dependencies aren't available, fall back to a `Blocked by: #<n>, #<n>` line at the top of the child body. A ticket is unblocked when every blocker is closed.
- **Count open blockers**: `gh api 'repos/{owner}/{repo}/issues/<n>' --jq .issue_dependencies_summary.blocked_by` (open blockers only; 0 means startable).
- **Comment on an issue**: `gh api 'repos/{owner}/{repo}/issues/<number>/comments' -F body=@<file>` (or `-f body="..."` for one line).
- **Apply / remove labels**: `gh api 'repos/{owner}/{repo}/issues/<number>/labels' -f 'labels[]=<label>'` / `gh api -X DELETE 'repos/{owner}/{repo}/issues/<number>/labels/<label>'`.
- **Create a label the repo lacks**: `gh api 'repos/{owner}/{repo}/labels' -f name=<label>`.
- **Assign**: `gh api 'repos/{owner}/{repo}/issues/<number>/assignees' -f 'assignees[]=<login>'`. Your own login is `gh api user --jq .login`.
- **Close**: post the explanation as a comment first, then `gh api -X PATCH 'repos/{owner}/{repo}/issues/<number>' -f state=closed`.

File issues only into the user's own repo. Never file into `mattpocock/skills` (the repo these skills come from) unless the user owns it. In a fork, `{owner}/{repo}` can resolve to the upstream parent, so before the first issue of a session, check the target with `gh api 'repos/{owner}/{repo}' --jq .full_name` and confirm it with the user if it is not their repo.

## Pull requests

- **Open a PR**: push the branch, then `gh api 'repos/{owner}/{repo}/pulls' -f title="..." -f head=<branch> -f base=<base> -F body=@<file>`. Add `-F draft=true` for a draft. `Closes #<n>` lines in the body close those issues when the PR merges.
- **Rewrite the body**: `gh api -X PATCH 'repos/{owner}/{repo}/pulls/<number>' -F body=@<file>`.
- **Comment on a PR**: the same call as **Comment on an issue**, with the PR's number.
- **Mark a draft ready for review**: this is the one operation with no REST call. In a Claude Code cloud session: `gh api -X POST 'repos/{owner}/{repo}/pulls/<number>/ccr/ready_for_review'`. On a local machine: `gh pr ready <number>`. Try the first; on a 404, use the second.

## Pull requests as a triage surface

**PRs as a request surface: no.** _(Set to `yes` if this repo treats external PRs as feature requests; `/triage` reads this flag.)_

When set to `yes`, PRs run through the same labels and states as issues:

- **Read a PR**: `gh api 'repos/{owner}/{repo}/pulls/<number>'` for the body, the issue comments call above for its comments, and `gh api 'repos/{owner}/{repo}/pulls/<number>' -H 'Accept: application/vnd.github.diff'` for the diff.
- **List external PRs for triage**: `gh api 'repos/{owner}/{repo}/pulls?state=open&per_page=100&page=1' --jq '.[] | select(.author_association | IN("OWNER","MEMBER","COLLABORATOR") | not) | {number, title, author: .user.login, author_association, labels: [.labels[].name]}'`.
- **Comment / label**: the issue calls above, with the PR's number. **Close**: `gh api -X PATCH 'repos/{owner}/{repo}/pulls/<number>' -f state=closed`.

GitHub shares one number space across issues and PRs, so a bare `#42` may be either: `gh api 'repos/{owner}/{repo}/issues/42' --jq 'has("pull_request")'` prints `true` for a PR.

## When a skill says "publish to the issue tracker"

Create a GitHub issue.

## When a skill says "fetch the relevant ticket"

Read it as in **Read an issue** above.

## Wayfinding operations

Used by `/wayfinder`. The **map** is a single issue with **child** issues as tickets.

- **Map**: a single issue labelled `wayfinder:map`, holding the Notes / Decisions-so-far / Fog body. Create it as in **Create an issue**, with `-f 'labels[]=wayfinder:map'`.
- **Child ticket**: an issue linked to the map as a GitHub sub-issue (see **Make an issue a sub-issue of a parent**). Where sub-issues aren't enabled, add the child to a task list in the map body and put `Part of #<map>` at the top of the child body. Labels: `wayfinder:<type>` (`research`/`prototype`/`grilling`/`task`). Once claimed, the ticket is assigned to the driving dev.
- **Blocking**: see **Blocking** under Conventions.
- **Frontier query**: list the map's open sub-issues with no assignee and no open blocker, in map order; the first wins. `gh api 'repos/{owner}/{repo}/issues/<map>/sub_issues?per_page=100&page=1' --jq '.[] | select(.state == "open" and (.assignees | length) == 0 and .issue_dependencies_summary.blocked_by == 0) | "#\(.number) \(.title)"'`. Without sub-issues, read the children from the map's task list instead, and drop any with an assignee or an open issue in its `Blocked by` line.
- **Claim**: assign the ticket to yourself (see **Assign**), the session's first write.
- **Resolve**: comment the answer, then close the issue (see **Close**), then append a context pointer (gist + link) to the map's Decisions-so-far.
