#!/usr/bin/env bash
# Stop hook: the agent can't finish a turn with unfinished ticket work.
# If this branch changes api/ or web/, scripts/done-check.sh must pass.
# After 3 blocked attempts in one session it lets the agent stop and tells it to
# escalate on the ticket instead of looping. A final message starting with
# QUESTION: is always allowed through, so the agent can stop to ask a person.
set -uo pipefail
ROOT="${CLAUDE_PROJECT_DIR:-$(pwd)}"
source "$ROOT/scripts/lib.sh"
input="$(cat)"
field() { printf '%s' "$input" | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{try{const v=JSON.parse(s)[process.argv[1]];console.log(v==null?"":String(v))}catch{console.log("")}})' "$1"; }
session="$(field session_id)"; session="${session:-unknown}"
last="$(field last_assistant_message)"

# Stopping to ask a person is always allowed, and visible: the message must start with QUESTION:
case "$(printf '%s' "$last" | sed -e 's/^[[:space:]]*//' | head -c 9)" in QUESTION:) exit 0;; esac

# Nothing to gate on the base branch or when no code changed (a plain conversation).
[ "$(branch)" = "$BASE_BRANCH" ] && exit 0
[ -z "$(changed_files | grep -E '^(api|web)/' || true)" ] && exit 0

# Reviewing someone else's pull request: the branch was checked out, not worked on here.
# No RED check for it, nothing uncommitted, and nothing that isn't already pushed.
if [ ! -f "$STATE_DIR/red-$(branch_key)" ] \
   && [ -z "$(git -C "$ROOT" status --porcelain)" ] \
   && [ "$(git -C "$ROOT" rev-list --count '@{upstream}..HEAD' 2>/dev/null || echo 1)" = 0 ]; then
  exit 0
fi

mkdir -p "$STATE_DIR"
counter="$STATE_DIR/stop-blocks-$session"
if out="$(bash "$ROOT/scripts/done-check.sh" 2>&1)"; then rm -f "$counter"; exit 0; fi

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
