# Ticket 0: set up your development environment

Create this as a GitHub issue labelled `ready`. It's the first ticket on a new machine, and it goes through the same process as any other ticket, readiness check included.

**Title:** Set up the development environment on this machine

**Story:** As a new developer on this team, I need a working copy of the whole application on my own machine, so that I can prove my changes work before anyone reviews them.

**Acceptance criteria**
1. The tools the project needs are installed: a JDK (21 or later), Node.js (22 or later), PostgreSQL, the GitHub CLI, and a headless browser for verification (`cd web && npx playwright install --with-deps chromium`).
2. PostgreSQL is running, with a database `issues` owned by user `issues` (password `issues`). These are development-only credentials.
3. `bash scripts/test-all.sh` passes.
4. `bash scripts/smoke.sh` passes: the whole application builds, starts and answers real requests.
5. The API runs with `cd api && ./mvnw spring-boot:run`, the web app with `cd web && npm run dev`, and adding an issue in the browser shows it in the list and keeps it after a reload.
6. Anything you had to work out that a new developer would also need is added to the README's "Run it locally" section, in a pull request.

**Notes**
- This is a disposable machine for this work. You may install system packages.
- Don't change the application code for this ticket. If something in the code stops it working, say so on the ticket.
