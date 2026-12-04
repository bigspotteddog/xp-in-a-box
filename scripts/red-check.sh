#!/usr/bin/env bash
# RED check: before any implementation, prove that
#   1. there are new or changed tests on this branch,
#   2. those tests fail, and
#   3. every other test still passes.
# On success it records a marker that unlocks editing src/ for this branch.
set -uo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"

if [ "$(branch)" = "$BASE_BRANCH" ]; then
  echo "RED check: you're on $BASE_BRANCH. Work on a ticket branch (git switch -c ticket-<n>-<slug>)." >&2
  exit 1
fi

new_tests=()
while IFS= read -r f; do new_tests+=("$f"); done < <(changed_files test/ | grep -E '\.test\.js$' || true)
if [ ${#new_tests[@]} -eq 0 ]; then
  echo "RED check failed: no new or changed test files under test/. Write the failing tests first." >&2
  exit 1
fi

echo "New or changed tests: ${new_tests[*]}"
new_out="$(node --test "${new_tests[@]}" 2>&1)"; new_status=$?
if [ $new_status -eq 0 ]; then
  echo "$new_out" | tail -15
  echo "RED check failed: the new tests pass already. A test that passes before the change proves nothing about the change." >&2
  exit 1
fi

all_tests=()
while IFS= read -r f; do all_tests+=("$f"); done < <(cd "$ROOT" && find test -name '*.test.js' | sort)
old_tests=()
for t in "${all_tests[@]}"; do
  skip=0; for n in "${new_tests[@]}"; do [ "$t" = "$n" ] && skip=1; done
  [ $skip -eq 0 ] && old_tests+=("$t")
done
if [ ${#old_tests[@]} -gt 0 ]; then
  old_out="$(node --test "${old_tests[@]}" 2>&1)" || {
    echo "$old_out" | tail -25
    echo "RED check failed: existing tests are failing too. Fix the baseline before starting, or ask on the ticket." >&2
    exit 1
  }
fi

mkdir -p "$STATE_DIR"
{
  echo "branch: $(branch)"
  echo "time: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "new tests: ${new_tests[*]}"
  echo "--- failing output ---"
  echo "$new_out" | grep -E '^not ok|^# (tests|pass|fail)|AssertionError|Error' | head -40
} > "$STATE_DIR/red-$(branch_key)"

echo "$new_out" | grep -E '^not ok|^# (tests|pass|fail)' || true
echo
echo "RED check passed: the new tests fail and the existing tests pass."
echo "Before implementing, read the failure above and confirm it fails for the reason you expect"
echo "(a missing feature, not a typo or a broken import). Note that reason in your evidence file."
