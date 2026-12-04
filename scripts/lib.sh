# Shared helpers for the gate scripts.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BASE_BRANCH="${BASE_BRANCH:-main}"
STATE_DIR="$ROOT/.agent/state"
EVIDENCE_DIR="$ROOT/.agent/evidence"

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
