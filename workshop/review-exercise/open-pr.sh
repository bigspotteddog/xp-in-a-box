#!/usr/bin/env bash
# Opens the review exercise in your copy of the repository: an issue for ticket C and a pull
# request with a prepared implementation of it, to review in the workshop. Safe to run again.
#
#   bash workshop/review-exercise/open-pr.sh
#
# Run it right after scripts/setup-github.sh, before you merge anything else, so the patch
# applies cleanly. It works in a temporary checkout and doesn't touch your working copy.
set -euo pipefail
cd "$(dirname "$0")/../.."
here=workshop/review-exercise
branch=review-exercise/time-ago

command -v gh >/dev/null || { echo "Install the GitHub CLI first, then run: gh auth login" >&2; exit 1; }
repo="$(gh repo view --json nameWithOwner -q .nameWithOwner)"

existing="$(gh pr list --repo "$repo" --head "$branch" --state all --json url -q '.[0].url')"
if [ -n "$existing" ]; then
  echo "The review exercise is already open: $existing"
  exit 0
fi

# The issue, labelled in-review so no agent picks it up as work to do.
title="$(sed -n 's/^\*\*Title:\*\* *//p' "$here/ticket-c.md" | head -1)"
issue="$(gh issue list --repo "$repo" --state all --limit 500 --json number,title \
         -q ".[] | select(.title == \"$title\") | .number" | head -1)"
if [ -z "$issue" ]; then
  body="$(awk 'found { print } /^\*\*Title:\*\*/ { found = 1 }' "$here/ticket-c.md" | sed -e '/./,$!d')"
  url="$(gh issue create --repo "$repo" --title "$title" --body "$body" --label in-review)"
  issue="${url##*/}"
fi
echo "  issue: #$issue $title"

# Apply the patch to main if it still fits; otherwise to the repository's first commit, which
# in a copy made from the template is the template as it was.
git fetch -q origin main
base=origin/main
tmp="$(mktemp -d)"
trap 'git worktree remove --force "$tmp" >/dev/null 2>&1 || true; rm -rf "$tmp"' EXIT
git worktree add -q --detach "$tmp" "$base"
if ! git -C "$tmp" apply --check "$PWD/$here/time-ago.patch" 2>/dev/null; then
  base="$(git rev-list --max-parents=0 origin/main | tail -1)"
  git -C "$tmp" checkout -q --detach "$base"
  git -C "$tmp" apply --check "$PWD/$here/time-ago.patch" || {
    echo "error: the prepared patch doesn't apply to main or to the first commit." >&2; exit 1; }
fi
git -C "$tmp" apply --index "$PWD/$here/time-ago.patch"
git -C "$tmp" commit -q -m "Show how long ago each issue was added" -m "Prepared for the workshop's review exercise."
git -C "$tmp" push -q --force origin "HEAD:refs/heads/$branch"

pr="$(gh pr create --repo "$repo" --base main --head "$branch" --title "$title" \
      --body "Closes #$issue"$'\n\n'"$(cat "$here/pr-body.md")")"
echo "  pull request: $pr"
echo "Done. Review it on GitHub, comment on the lines that need it, and don't merge it."
