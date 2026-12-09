#!/usr/bin/env bash
# Run the whole application for real and exercise it the way the browser does:
# build the web app, start the API against Postgres, serve the web app with its
# /api proxy, make real requests, and open the page in a headless browser (screenshots and a
# trace go to .agent/evidence/<branch>/smoke/). Fails on any unexpected status, a server error
# in the log, or a console error in the browser.
# Needs a running Postgres (see tickets/001-set-up-your-environment.md).
set -uo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"

API_PORT="${SMOKE_API_PORT:-18080}"; WEB_PORT="${SMOKE_WEB_PORT:-14173}"; LOG="$STATE_DIR/smoke-api.log"
(cd api && ./mvnw -q -B -DskipTests package) || { echo "FAIL api build"; exit 1; }
ensure_web_deps || exit 1
(cd web && npm run build --silent) || { echo "FAIL web build"; exit 1; }

java -jar api/target/issues-api-*.jar --server.port=$API_PORT > "$LOG" 2>&1 &
API_PID=$!
API_URL="http://127.0.0.1:$API_PORT" "$ROOT/web/node_modules/.bin/vite" preview "$ROOT/web" --host 127.0.0.1 --port $WEB_PORT --strictPort > "$STATE_DIR/smoke-web.log" 2>&1 &
WEB_PID=$!
trap 'kill $API_PID $WEB_PID 2>/dev/null; wait 2>/dev/null' EXIT

up=0
for _ in $(seq 1 120); do
  curl -s "http://127.0.0.1:$API_PORT/actuator/health" | grep -q UP && { up=1; break; }
  if ! kill -0 $API_PID 2>/dev/null; then echo "FAIL the API exited:"; tail -30 "$LOG"; exit 1; fi
  sleep 0.5
done
[ $up -eq 1 ] || { echo "FAIL the API didn't report healthy within 60 seconds:"; tail -30 "$LOG"; exit 1; }
for _ in $(seq 1 40); do curl -s -o /dev/null "http://127.0.0.1:$WEB_PORT/" && break; sleep 0.25; done

fail=0
check() { # method path expected_status [json_body]  (through the web server, like the browser)
  local code
  if [ -n "${4:-}" ]; then
    code=$(curl -s -o /dev/null -w '%{http_code}' -X "$1" -H 'Content-Type: application/json' -d "$4" "http://127.0.0.1:$WEB_PORT$2")
  else
    code=$(curl -s -o /dev/null -w '%{http_code}' -X "$1" "http://127.0.0.1:$WEB_PORT$2")
  fi
  if [ "$code" = "$3" ]; then echo "ok   $1 $2 -> $code"; else echo "FAIL $1 $2 -> $code (expected $3)"; fail=1; fi
}

check GET  /                       200
check GET  /api/issues             200
check POST /api/issues             201 '{"title":"smoke test"}'
check POST /api/issues             400 '{"title":""}'
check GET  /api/issues/999999999   404

# The page in a real browser: screenshots at phone and desktop width, a trace, no console errors.
node "$ROOT/scripts/browser-check.mjs" "http://127.0.0.1:$WEB_PORT/" "$EVIDENCE_DIR/$(branch_key)/smoke" || fail=1

if grep -E ' ERROR |Exception' "$LOG" | grep -v 'MethodArgumentNotValidException' >/dev/null; then
  echo "FAIL the API log has errors:"; grep -E ' ERROR |Exception' "$LOG" | head -10; fail=1
fi
exit $fail
