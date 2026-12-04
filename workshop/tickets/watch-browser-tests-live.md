# Environment ticket: watch browser tests live

Written by the team after the first rehearsal (2026-12-03): "I like to be able to see things in
the browser and maybe even see it being tested in the browser." Today you can open the app through
an SSH tunnel and look at screenshots and traces afterwards, but you can't watch the agent work.

This ticket lives in `workshop/tickets/`, not `tickets/`, so `scripts/setup-github.sh` doesn't
create it for every attendee. To use it, create the issue by hand and label it `ready`.

It changes files the agent normally leaves alone (`scripts/`, maybe `CLAUDE.md` and
`.claude/settings.json`). That's allowed because this is a team-written ticket asking for exactly
that change.

**Title:** Let a person watch the agent's browser tests live

**Story:** As the person pairing with the agent, I want to watch its browser tests as they happen,
from the browser on my own laptop, so that I can see what it checks and stop it early if it's
testing the wrong thing.

**Acceptance criteria**
1. One command on the machine starts live viewing (for example `bash scripts/watch.sh`). It prints
   the SSH tunnel to add and the URL to open on your laptop.
2. With viewing on, the agent's browser checks (`scripts/browser-check.mjs` and its own Playwright
   scripts) run in a visible browser, and a person watching through the tunnel sees pages load,
   fields fill in and buttons get clicked, as they happen.
3. With viewing off, everything runs headless exactly as it does today, and `test-all.sh` and
   `smoke.sh` are no slower.
4. Screenshots and traces are saved either way.
5. Nothing new is reachable from the internet. Anything it serves listens on 127.0.0.1 only and is
   reached through the SSH tunnel.
6. It works on the workshop machine: Ubuntu 24.04, 2 CPUs, 8 GB, installed with `sudo apt-get`.
7. The README explains how to watch, and the pull request's evidence includes a screenshot of the
   live view taken from the laptop side.

**Notes**
- Two approaches we know of. Compare them in your readiness comment and recommend one:
  - a virtual display (Xvfb) with a VNC server and noVNC, so the whole browser window is visible
    in a browser tab;
  - Chrome's remote debugging port, viewed from `chrome://inspect` on the laptop: less to install,
    but a rougher, lower-frame-rate view of one page.
- Ask before choosing something that needs a new paid service or opens a port to the internet.
