#!/usr/bin/env bash
# PreToolUse hook for Edit/Write/MultiEdit/NotebookEdit.
# - Blocks edits to application code (api/src/main, web/src) until the RED check has passed on this branch.
# - Blocks edits to the gate state the scripts write (.agent/state/).
# Exit 2 blocks the tool call; stderr tells the agent why.
set -uo pipefail
ROOT="${CLAUDE_PROJECT_DIR:-$(pwd)}"
input="$(cat)"
file="$(printf '%s' "$input" | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{try{const j=JSON.parse(s);console.log((j.tool_input&&(j.tool_input.file_path||j.tool_input.notebook_path))||"")}catch{console.log("")}})')"
[ -z "$file" ] && exit 0
rel="${file#"$ROOT"/}"

case "$rel" in
  .agent/state/*)
    echo "Blocked: .agent/state/ is written only by the gate scripts. Run scripts/red-check.sh or scripts/done-check.sh instead." >&2
    exit 2;;
  api/src/test/*|web/src/*.test.ts|web/src/*.test.tsx)
    ;; # tests can always be written
  api/src/main/*|web/src/*|web/public/*|web/index.html)
    branch="$(git -C "$ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null || echo unknown)"
    if [ "$branch" = "${BASE_BRANCH:-main}" ]; then
      echo "Blocked: don't change application code on ${BASE_BRANCH:-main}. Do the readiness analysis on the ticket, then create a ticket branch." >&2
      exit 2
    fi
    if [ ! -f "$ROOT/.agent/state/red-$(echo "$branch" | tr '/' '-')" ]; then
      echo "Blocked: no RED check on branch $branch yet. Write the failing tests (api/src/test or web/src/**/*.test.tsx), then run scripts/red-check.sh. Implementation is unlocked when the new tests fail and the old ones pass." >&2
      exit 2
    fi;;
esac
exit 0
