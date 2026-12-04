# Shared helpers for the gate scripts.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BASE_BRANCH="${BASE_BRANCH:-main}"
STATE_DIR="$ROOT/.agent/state"
EVIDENCE_DIR="$ROOT/.agent/evidence"
mkdir -p "$STATE_DIR" "$EVIDENCE_DIR"

branch() { git -C "$ROOT" rev-parse --abbrev-ref HEAD; }
branch_key() { branch | tr '/' '-'; }

# Files changed on this branch compared with the base branch, including
# uncommitted and untracked files. Optional path prefix filter as $1.
changed_files() {
  local prefix="${1:-}"
  {
    git -C "$ROOT" diff --name-only "$BASE_BRANCH"...HEAD 2>/dev/null || true
    git -C "$ROOT" diff --name-only HEAD
    git -C "$ROOT" ls-files --others --exclude-standard
  } | sort -u | while read -r f; do
    [ -n "$f" ] && [ -e "$ROOT/$f" ] && case "$f" in "$prefix"*) echo "$f";; esac
  done
}

is_test_file() {
  case "$1" in
    api/src/test/*|web/src/*.test.ts|web/src/*.test.tsx) return 0;;
  esac
  return 1
}

# Install the web app's dependencies if they're missing or older than the lockfile.
# Without them every web script fails with "vitest: not found" or "vite: not found".
ensure_web_deps() {
  local nm="$ROOT/web/node_modules"
  if [ ! -x "$nm/.bin/vitest" ] || [ "$ROOT/web/package-lock.json" -nt "$nm/.package-lock.json" ]; then
    echo "== installing web dependencies (npm ci)"
    (cd "$ROOT/web" && npm ci --no-audit --no-fund --loglevel=error) || { echo "FAIL npm ci in web/"; return 1; }
  fi
}
