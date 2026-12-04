#!/usr/bin/env bash
# RED check: before any implementation, prove that
#   1. there are new or changed tests on this branch,
#   2. those tests fail, and
#   3. the existing tests passed at the commit you started from.
# (3) runs in a temporary copy of the starting commit, because in Java a new test
# that calls a method that doesn't exist yet stops the whole test tree compiling.
# On success it records a marker that unlocks editing application code on this branch.
set -uo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"

if [ "$(branch)" = "$BASE_BRANCH" ]; then
  echo "RED check: you're on $BASE_BRANCH. Work on a ticket branch (git switch -c ticket-<n>-<slug>)." >&2
  exit 1
fi

ensure_web_deps || exit 1

api_tests=(); web_tests=()
while IFS= read -r f; do
  is_test_file "$f" || continue
  case "$f" in
    api/*) [[ "$f" == *.java ]] && api_tests+=("$(basename "$f" .java)");;
    web/*) web_tests+=("${f#web/}");;
  esac
done < <(changed_files)

if [ ${#api_tests[@]} -eq 0 ] && [ ${#web_tests[@]} -eq 0 ]; then
  echo "RED check failed: no new or changed tests (api/src/test/... or web/src/**/*.test.tsx). Write the failing tests first." >&2
  exit 1
fi

# 3. Baseline: the full suite at the starting commit, cached per commit.
start="$(git merge-base "$BASE_BRANCH" HEAD 2>/dev/null || git rev-parse HEAD)"
if [ ! -f "$STATE_DIR/baseline-green-$start" ]; then
  echo "Checking the existing tests at the starting commit ${start:0:7} (one-time per commit)..."
  wt="$(mktemp -d)/baseline"
  git worktree add -q --detach "$wt" "$start"
  [ -d "$ROOT/web/node_modules" ] && ln -s "$ROOT/web/node_modules" "$wt/web/node_modules"
  if ! base_out="$(bash "$wt/scripts/test-all.sh" 2>&1)"; then
    git worktree remove --force "$wt"
    echo "$base_out" | tail -30
    echo "RED check failed: the existing tests already fail at the starting commit. Fix the baseline first, or ask on the ticket." >&2
    exit 1
  fi
  git worktree remove --force "$wt"
  touch "$STATE_DIR/baseline-green-$start"
fi

# 1 and 2. The new tests must fail.
out=""; failed=0
if [ ${#api_tests[@]} -gt 0 ]; then
  list="$(IFS=,; echo "${api_tests[*]}")"
  echo "New or changed API tests: $list"
  api_out="$(cd api && ./mvnw -q -B test -Dtest="$list" -Dsurefire.failIfNoSpecifiedTests=false 2>&1)" || failed=1
  out+="$api_out"$'\n'
fi
if [ ${#web_tests[@]} -gt 0 ]; then
  echo "New or changed web tests: ${web_tests[*]}"
  web_out="$(cd web && npx vitest run "${web_tests[@]}" 2>&1)" || failed=1
  out+="$web_out"$'\n'
fi

if [ $failed -eq 0 ]; then
  echo "$out" | tail -20
  echo "RED check failed: the new tests pass already. A test that passes before the change proves nothing about the change." >&2
  exit 1
fi

summary="$(echo "$out" | grep -E 'COMPILATION ERROR|cannot find symbol|symbol:|Tests run:.*Fail|FAIL |AssertionError|expected|✗|×' | head -30)"
{
  echo "branch: $(branch)"
  echo "time: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "start commit: $start"
  echo "new api tests: ${api_tests[*]:-}"
  echo "new web tests: ${web_tests[*]:-}"
  echo "--- failure ---"
  echo "$summary"
} > "$STATE_DIR/red-$(branch_key)"

echo "$summary"
echo
echo "RED check passed: the new tests fail, and the existing tests passed at the starting commit."
echo "Read the failure above. A compile error for the method or class you're about to add is a valid red;"
echo "a typo, a broken import or a misconfigured test is not. Write the reason in your evidence file."
