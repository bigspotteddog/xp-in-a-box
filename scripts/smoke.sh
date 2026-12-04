#!/usr/bin/env bash
# Run the app for real and exercise it over HTTP. Fails on any unexpected status.
set -uo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"

PORT="${SMOKE_PORT:-3917}"
DATA="$(mktemp -d)/issues.json"
PORT=$PORT DATA_FILE="$DATA" node src/server.js > "$STATE_DIR/smoke-server.log" 2>&1 &
PID=$!
trap 'kill $PID 2>/dev/null' EXIT

for _ in $(seq 1 50); do curl -s -o /dev/null "http://127.0.0.1:$PORT/" && break; sleep 0.1; done

fail=0
check() { # method path expected_status [json_body]
  local code
  if [ -n "${4:-}" ]; then
    code=$(curl -s -o /dev/null -w '%{http_code}' -X "$1" -H 'Content-Type: application/json' -d "$4" "http://127.0.0.1:$PORT$2")
  else
    code=$(curl -s -o /dev/null -w '%{http_code}' -X "$1" "http://127.0.0.1:$PORT$2")
  fi
  if [ "$code" = "$3" ]; then echo "ok   $1 $2 -> $code"; else echo "FAIL $1 $2 -> $code (expected $3)"; fail=1; fi
}

check GET  /                200
check GET  /api/issues      200
check POST /api/issues      201 '{"title":"smoke test"}'
check POST /api/issues      400 '{}'
check GET  /no-such-page    404

if grep -qiE 'error|exception' "$STATE_DIR/smoke-server.log"; then
  echo "FAIL server log contains errors:"; cat "$STATE_DIR/smoke-server.log"; fail=1
fi
exit $fail
