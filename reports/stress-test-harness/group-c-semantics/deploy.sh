#!/bin/bash
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR"
/usr/local/bin/sf project deploy start --source-dir harness --target-org tl-stress-3 --test-level NoTestRun --ignore-conflicts --wait 30 --json > results/deploy.json 2>/dev/null
python3 - <<'PY'
import json
raw = open('results/deploy.json').read()
d = json.loads(raw[raw.find('{'):])
r = d.get('result', {})
print('status', r.get('status'), 'success', r.get('success'), d.get('message', '')[:300])
fails = r.get('details', {}).get('componentFailures', [])
fails = fails if isinstance(fails, list) else [fails]
for f in fails:
    print('FAIL', f.get('fullName'), f.get('problem'), f.get('lineNumber'))
PY
