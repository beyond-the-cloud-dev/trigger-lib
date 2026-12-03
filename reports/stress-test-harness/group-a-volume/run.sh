#!/bin/bash
# usage: run.sh <org-alias> <script.apex> [label]
ORG="$1"; SCRIPT="$2"; LABEL="${3:-$(basename "$SCRIPT" .apex)}"
DIR="$(cd "$(dirname "$0")" && pwd)"
OUT="$DIR/results/$ORG-$LABEL.json"
/usr/local/bin/sf apex run --file "$SCRIPT" --target-org "$ORG" --json > "$OUT" 2>/dev/null
python3 "$DIR/parse.py" "$OUT"
