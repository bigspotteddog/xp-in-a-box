#!/usr/bin/env bash
# Definition of done, as a check instead of an instruction. Every line must pass:
#   - the RED check ran on this branch before implementation
#   - all tests pass
#   - the app runs and the smoke checks pass, including the browser check
#   - a web change has screenshots of the new behavior
#   - an evidence file exists, is newer than the last code change, and fills in
#     every required section
set -uo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"

problems=()
key="$(branch_key)"

[ -f "$STATE_DIR/red-$key" ] || problems+=("No RED check recorded for this branch. Run scripts/red-check.sh with the new failing tests before implementing.")

if ! test_out="$(bash scripts/test-all.sh 2>&1)"; then
  problems+=("Tests are failing:"$'\n'"$(echo "$test_out" | grep -E 'Tests run:.*Fail|FAIL|ERROR\]|×|✗' | head -20)")
fi

if ! smoke_out="$(bash scripts/smoke.sh 2>&1)"; then
  problems+=("The app's smoke checks failed:"$'\n'"$(echo "$smoke_out" | grep FAIL)")
fi

# A change to the web app needs screenshots of the new behavior, not just the smoke check's.
if [ -n "$(changed_files web/ | grep -E '^web/(src/|public/|index\.html)' | grep -v '\.test\.tsx\?$' || true)" ]; then
  shots="$(find "$EVIDENCE_DIR/$key" -name '*.png' -not -path '*/smoke/*' 2>/dev/null | head -1)"
  [ -n "$shots" ] || problems+=("No screenshots of the new behavior. Save them in .agent/evidence/$key/ (see CLAUDE.md, section 4).")
fi

ev="$EVIDENCE_DIR/$key.md"
if [ ! -f "$ev" ]; then
  problems+=("No evidence file. Copy prompts/evidence-template.md to .agent/evidence/$key.md and fill it in.")
else
  for h in "## Ticket" "## Acceptance criteria" "## RED" "## Commands and output" "## Running app" "## Quality bar"; do
    body="$(awk -v h="$h" '$0==h{f=1;next} /^## /{f=0} f' "$ev" | grep -v '^\s*$' | grep -v '^<!--' || true)"
    [ -n "$body" ] || problems+=("Evidence section '$h' is missing or empty.")
  done
  newest_change=$(changed_files | grep -E '^(api|web)/' | while read -r f; do node -e 'console.log(Math.floor(require("fs").statSync(process.argv[1]).mtimeMs))' "$f"; done | sort -n | tail -1)
  ev_time=$(node -e 'console.log(Math.floor(require("fs").statSync(process.argv[1]).mtimeMs))' "$ev")
  if [ -n "$newest_change" ] && [ "$ev_time" -lt "$newest_change" ]; then
    problems+=("The evidence file is older than the latest code change. Re-run the checks and update the evidence.")
  fi
fi

if [ ${#problems[@]} -gt 0 ]; then
  echo "NOT DONE. The done check found ${#problems[@]} problem(s):"
  for p in "${problems[@]}"; do echo "- $p"; done
  exit 1
fi
echo "DONE CHECK PASSED. Tests pass, the app runs, and the evidence is complete."
echo "Next: push the branch, open the PR with the evidence file as its body, and move the ticket to review."
