# tests/dev/check_no_merge_settings.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
f="$ROOT/pipelines/dev-pipeline/no-merge-settings.json"
test -f "$f" || { echo "FAIL: no-merge-settings.json missing"; exit 1; }
# Valid JSON AND denies gh pr merge.
python3 -c "
import json,sys
d=json.load(open('$f'))
deny=d.get('permissions',{}).get('deny',[])
assert 'Bash(gh pr merge)' in deny, 'deny must contain Bash(gh pr merge)'
assert 'Bash(gh api *merge*)' in deny, 'deny must block merging through gh api'
" || { echo "FAIL: invalid JSON or missing deny rule"; exit 1; }
echo "PASS"
