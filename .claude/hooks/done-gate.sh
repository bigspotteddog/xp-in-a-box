#!/usr/bin/env bash
# Stop hook: the agent can't finish a turn with unfinished ticket work.
# If this branch changes src/, test/ or public/, scripts/done-check.sh must pass.
# After 3 blocked attempts in one session it lets the agent stop and tells it to
# escalate on the ticket instead of looping.
set -uo pipefail
ROOT="${CLAUDE_PROJECT_DIR:-$(pwd)}"
source "$ROOT/scripts/lib.sh"
input="$(cat)"
session="$(printf '%s' "$input" | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{try{console.log(JSON.parse(s).session_id||"unknown")}catch{console.log("unknown")}})')"

# Nothing to gate on the base branch or when no code changed (a plain conversation).
[ "$(branch)" = "$BASE_BRANCH" ] && exit 0
[ -z "$(changed_files | grep -E '^(src|test|public)/' || true)" ] && exit 0

out="$(bash "$ROOT/scripts/done-check.sh" 2>&1)" && exit 0

mkdir -p "$STATE_DIR"
counter="$STATE_DIR/stop-blocks-$session"
n=$(( $(cat "$counter" 2>/dev/null || echo 0) + 1 ))
echo "$n" > "$counter"

if [ "$n" -gt 3 ]; then
  node -e 'console.log(JSON.stringify({systemMessage: "Done gate: still failing after 3 attempts. The agent should write the problem on the ticket and stop; a person needs to look."}))'
  exit 0
fi

reason="The done gate rejected this (attempt $n of 3). Fix these, then try again:
$out

If you can't fix it, or you're missing information, write the problem on the ticket and move it to questions instead of guessing."
REASON="$reason" node -e 'console.log(JSON.stringify({decision: "block", reason: process.env.REASON}))'
exit 0
