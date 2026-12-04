#!/usr/bin/env bash
# Run every test: the API (JUnit, against a real embedded Postgres) and the web app (Vitest).
set -uo pipefail
source "$(dirname "$0")/lib.sh"
status=0
echo "== api"; (cd "$ROOT/api" && ./mvnw -q -B test) || status=1
echo "== web"; { ensure_web_deps && (cd "$ROOT/web" && npm test --silent); } || status=1
exit $status
