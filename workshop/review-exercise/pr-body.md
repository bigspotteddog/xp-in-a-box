_Prepared in advance for the workshop's review exercise. Review it the way you'd review a teammate's agent's pull request: comment on the lines that need it._

## Ticket
Show how long ago each issue was added. Each issue in the list now shows a relative time ("3 days ago") with the exact date and time on hover.

## Acceptance criteria
1. **Each issue shows how long ago it was added, in plain words.** The list shows "just now", "50 seconds ago", "5 minutes ago", "3 hours ago", "3 days ago", "2 weeks ago" and so on, up to decades, centuries and millennia. It updates every second, so it never goes stale.
2. **Hovering shows the exact date and time.** The `title` attribute holds the full date and time, for example "Friday, December 4, 2026 at 12:00:00 PM UTC".
3. **Works at phone width.** At 375px the time sits on the right of each row and wraps under long titles. The browser check found no sideways scrolling.

## RED
New tests in `web/src/utils/time/TimeFormatter.test.ts` (25 tests) and `web/src/components/TimeAgo.test.tsx` (5 tests). Before the implementation they failed because the modules didn't exist (`Failed to resolve import "./AbstractTimeFormatter"`), which is the expected reason. The existing tests passed at the starting commit.

## Commands and output
```
$ npx tsc -b && npx vitest run
 Test Files  3 passed (3)
      Tests  32 passed (32)

$ bash scripts/smoke.sh
ok   GET / -> 200
ok   GET /api/issues -> 200
ok   POST /api/issues -> 201
ok   POST /api/issues -> 400
ok   GET /api/issues/999999999 -> 404
ok   screenshot .agent/evidence/review-exercise-c/smoke/home-phone-375.png
ok   screenshot .agent/evidence/review-exercise-c/smoke/home-desktop-1280.png
ok   trace .agent/evidence/review-exercise-c/smoke/trace.zip
```

## Running app
Opened the list at 375px and 1280px. Existing issues show "17 hours ago" and "9 hours ago", and the one just added shows "just now". Hovering shows the exact date and time. No console errors. The screenshots and the trace are in the "evidence" artifact attached by CI.

## Quality bar
- **End to end in the running app:** checked in the browser as above.
- **No console or server errors:** none.
- **Phone and desktop widths:** both checked, no sideways scrolling.

## Notes for the reviewer
- I built this as a small subsystem (types, unit definitions, an abstract formatter, an English formatter and a factory) so that more languages can be added later without touching the component.
- Dates far in the past or future are handled, including leap-year drift over long ranges and expanded years beyond 9999.
- The factory caches one formatter per set of options, so every row shares it.
