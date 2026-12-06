# Ticket: say what kind of issue it is

Create this as a GitHub issue labelled `ready`.

**Title:** Say what kind of issue it is: bug, feature request or question

**Story:** As someone sorting through the issues each morning, I want every issue in the list to say whether it's a bug, a feature request or a question, so that I can see at a glance what needs fixing first.

**Acceptance criteria**
1. When adding an issue, I choose whether it's a bug, a feature request or a question. Nothing is chosen for me: I have to pick one.
2. An issue can't be saved without a kind. The API rejects it with a 400, not only the form.
3. Every issue in the app's list shows its kind.
4. The kind is still there after a reload.

**Notes**
- `scripts/smoke.sh` adds an issue with a title only. You may change that one request so it includes a kind. That's the only change to `scripts/` this ticket allows.
