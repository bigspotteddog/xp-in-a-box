#!/usr/bin/env bash
# One-time setup for your copy of this repository on GitHub: creates the workflow labels and
# an issue for each ticket in tickets/, labelled `ready`. Safe to run again: it skips labels
# and issues that already exist.
#
# A ticket can depend on an earlier one, with a line like this in its file:
#   **Depends on:** 002-look-up-a-company.md
# Its issue is then marked "blocked by" that ticket's issue and isn't labelled `ready`.
# Label it `ready` yourself once the pull request it depends on is merged.
#
#   bash scripts/setup-github.sh
#
# Needs the GitHub CLI, signed in (gh auth login).
set -euo pipefail
cd "$(dirname "$0")/.."

command -v gh >/dev/null || { echo "Install the GitHub CLI first, then run: gh auth login" >&2; exit 1; }

repo="$(gh repo view --json nameWithOwner -q .nameWithOwner)"
if [ "$(gh repo view --json isFork -q .isFork)" = "true" ]; then
  echo "error: $repo is a fork. Pull requests from a fork go to the original repository by default," >&2
  echo "and GitHub Actions are off in forks. Create your copy with 'Use this template' instead." >&2
  exit 1
fi
# Make sure gh never targets any repository but this one.
gh repo set-default "$repo" >/dev/null
echo "Setting up $repo"

# Commits need a name and email. If this machine has none, use your GitHub name and your
# GitHub no-reply address, for this repository only, so your real email stays private.
if [ -z "$(git config user.name || true)" ] || [ -z "$(git config user.email || true)" ]; then
  login="$(gh api user -q .login)"
  git config user.name "$(gh api user -q '.name // .login')"
  git config user.email "$(gh api user -q .id)+$login@users.noreply.github.com"
  echo "  git identity: $(git config user.name) <$(git config user.email)> (this repository only)"
fi

label() { gh label create "$1" --color "$2" --description "$3" --force >/dev/null && echo "  label: $1"; }
label ready       0e8a16 "Ready for the agent to pick up"
label questions   d93f0b "The agent has questions; a person answers, then labels it ready"
label in-progress 1d76db "The agent is working on it"
label in-review   5319e7 "A pull request is waiting for human review"

existing="$(gh issue list --state all --limit 500 --json number,title -q '.[] | "\(.number)\t\(.title)"')"
issue_of_file="$(mktemp)"; trap 'rm -f "$issue_of_file"' EXIT   # "<file name>\t<issue number>"
for f in tickets/*.md; do
  title="$(sed -n 's/^\*\*Title:\*\* *//p' "$f" | head -1)"
  [ -n "$title" ] || { echo "  skip $f: no **Title:** line"; continue; }
  number="$(printf '%s\n' "$existing" | awk -F'\t' -v t="$title" '$2 == t { print $1; exit }')"
  if [ -n "$number" ]; then
    echo "  issue exists: $title (#$number)"
    printf '%s\t%s\n' "$(basename "$f")" "$number" >> "$issue_of_file"
    continue
  fi
  # Issues this ticket depends on, from its **Depends on:** line (file names of earlier tickets).
  blockers=""
  for dep in $(sed -n 's/^\*\*Depends on:\*\* *//p' "$f" | tr ',' ' '); do
    n="$(awk -F'\t' -v d="$dep" '$1 == d { print $2; exit }' "$issue_of_file")"
    if [ -n "$n" ]; then blockers="$blockers $n"; else echo "  warning: $f depends on $dep, which has no issue yet" >&2; fi
  done
  # The body is everything after the title line, without HTML comments.
  body="$(awk 'found { print } /^\*\*Title:\*\*/ { found = 1 }' "$f" \
          | perl -0pe 's/<!--.*?-->\n?//gs' | sed -e '/./,$!d')"
  if [ -z "$blockers" ]; then
    url="$(gh issue create --title "$title" --body "$body" --label ready)"
    echo "  issue: $title ($url)"
  else
    url="$(gh issue create --title "$title" --body "$body")"
    echo "  issue: $title ($url), not ready: blocked by$(printf ' #%s' $blockers)"
    for n in $blockers; do
      gh api -X POST "repos/$repo/issues/${url##*/}/dependencies/blocked_by" \
        -F issue_id="$(gh api "repos/$repo/issues/$n" -q .id)" >/dev/null \
        || echo "  warning: couldn't mark ${url##*/} as blocked by #$n; do it on GitHub" >&2
    done
  fi
  printf '%s\t%s\n' "$(basename "$f")" "${url##*/}" >> "$issue_of_file"
done

echo "Done. Start Claude Code here and say: \"Pick up the next ready issue.\""
