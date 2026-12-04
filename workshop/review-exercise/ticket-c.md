# Ticket C: the review exercise

This ticket comes with a pull request prepared in advance, so it isn't in `tickets/`:
`scripts/setup-github.sh` would label it `ready` and an agent would build it. The prepared pull
request (still to do) will live in this folder, with a script that opens it in an attendee's copy
of the repository, together with this issue.

**Title:** Show how long ago each issue was added

**Story:** As someone looking down the list, I want to see how long ago each issue was added, such as "3 days ago", so that I can spot the ones that have been waiting too long.

**Acceptance criteria**
1. Each issue in the list shows how long ago it was added, in plain words ("just now", "5 minutes ago", "3 days ago").
2. Hovering over it shows the exact date and time.
3. It works at phone width without making the list scroll sideways.
