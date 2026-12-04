# Quality bar: general web application

Acceptance criteria say what this ticket must do. A quality bar says what any good application of this kind must do, whether or not the ticket mentions it. Start small. Add a line whenever a build teaches you something, and note why.

## Must
- Every action the change touches works end to end in the running app, including the unhappy paths: empty input, invalid input, cancel or back.
- Data that should be saved is saved. Reload or query to confirm it; don't trust the screen.
- Errors show a clear message to the user, and the server returns the right status code.
- No errors in the browser console or the server log.
- Pages work at narrow (phone) and wide (desktop) widths without horizontal scrolling.

## Should
- Forms can be used with the keyboard alone, and every input has a label.
- The change doesn't slow down the pages it touches.

## How to check
1. Run the app and use the changed feature as a person would.
2. Exercise every action, including cancel buttons and invalid input. Check the console and the server log.
3. Reload, or query the stored data, to confirm what was saved.
4. Check one narrow and one wide width.

## History
<!-- Add a line each time this file changes: date, what changed, which build taught it. -->
- Initial version.
