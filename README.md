# Agent SDLC starter

A coding agent working the way a good developer on your team works: it asks its questions on the ticket before starting, writes a failing test before any code, proves the work in the running application, and opens a pull request that a person reviews.

Nothing here needs a special platform. It's [Claude Code](https://docs.claude.com/en/docs/claude-code/overview), a ticket board (GitHub Issues), Git, and a few small scripts. The point is to show what you can already do with tools you probably have.

The application is an ordinary enterprise-style stack, kept small: a **React** web app (`web/`), a **Spring Boot** API (`api/`) and **PostgreSQL**.

The app is an issue tracker, so "issue" means two things here. A **GitHub issue** is a ticket for the agent to work on. An **issue in the app** is what the app itself manages: the list you add to with the app's **Add** button.

## What's in it

| Piece | What it does | Where |
|---|---|---|
| Instructions | The workflow: readiness check, failing test first, build, verify, evidence, PR | `CLAUDE.md` |
| Readiness check | The agent posts its understanding and questions on the issue before starting. If anything is unclear, it labels the issue `questions` and stops. A person answers and moves it back to `ready`. | `CLAUDE.md`, `prompts/readiness-comment.md` |
| RED check | New tests must fail, and the existing tests must have passed at the starting commit, before implementation. Editing application code is blocked until it does. | `scripts/red-check.sh`, `.claude/hooks/gate-edits.sh` |
| Done gate | The agent can't end its turn with unfinished ticket work: all tests, a whole-application smoke check and a complete evidence file must pass. After three rejections it stops and escalates on the ticket. | `scripts/done-check.sh`, `.claude/hooks/done-gate.sh` |
| Quality bar | What any good application of this kind must do, beyond the ticket's acceptance criteria. Grows as builds teach you things. | `quality-bars/general.md` |
| CI gate | The same checks on GitHub, where the agent can't skip them, plus evidence required in the PR description. | `.github/workflows/gate.yml` |
| Retrospective | One question at the end of each session. The team decides what to change. | `prompts/retrospective.md` |
| Tickets | Ticket 1 (the agent sets up its own environment), the workshop's exercise tickets (a feature, a bug report, a change to the data model), and an extra feature ticket for anyone who finishes early. `scripts/setup-github.sh` turns each one into a GitHub issue, in file-name order. | `tickets/` |

The instructions ask. The hooks and CI enforce.

## Try it

1. On GitHub, click **Use this template**, then **Create a new repository** in your own account. Use the template, not a fork: in a fork, GitHub Actions are off and pull requests go to the original repository by default.
2. Clone your copy onto a machine that has Claude Code (see "Run it safely"), with the GitHub CLI signed in (`gh auth login`).
3. Run `bash scripts/setup-github.sh`. It creates the workflow labels (`ready`, `questions`, `in-progress`, `in-review`) and an issue labelled `ready` for each ticket in `tickets/`. If the machine has no git name and email, it sets your GitHub name and no-reply address for this repository.
4. Make a second clone for reviews, next to the first: `gh repo clone <you>/<your-repo> ~/review`.
5. Work each ticket through the same loop. You drive every step from the terminal; the agent doesn't watch GitHub, it acts when you tell it to.

| Step | Where | What you do |
|---|---|---|
| 1. Build | your repository, `claude` | Say *"Pick up the next ready issue."* It starts with ticket 1 and sets up everything the application needs, on its own. |
| 2. Answer | the issue on GitHub, then the terminal | If it asks questions, answer on the issue, then say *"I answered on the issue, pick it up again."* If it found no gaps, it has already started: no reply needed. If a ticket is too big to review, it proposes a split; you decide. |
| 3. Guided review | `~/review`, a new `claude` session | When the agent says the pull request is open, say *"Review pull request #N using prompts/review-guide.md."* A reviewer that didn't write the code posts one comment, "Where to look", and nothing else. |
| 4. Decide | the pull request on GitHub | Read "Read these first", look at the lines it points to, and answer its "Decisions for you" in one comment of your own. Better still, have a teammate review too. |
| 5. Fix | your repository, `claude -c`, or a new `claude` session | Say *"Address the review feedback on pull request #N."* It acts on your decisions, not on the guided review, re-runs every check and replies. A new session works just as well: the agent reads everything it needs from the pull request and the issue. Repeat 3 to 5 if needed. |
| 6. Merge | the pull request on GitHub | Merging is your approval. The agent never approves or merges. If an issue was blocked by this one, label it `ready` now. |

Everything the agent and the reviewer post comes from your GitHub account, so GitHub won't let you "Approve" or "Request changes" on these pull requests: comment instead. A teammate added as a collaborator can approve.

6. At the end, ask the retrospective question.

## Run it locally

Needs JDK 21+, Node 22+, and PostgreSQL with a database `issues` owned by user `issues` (password `issues`; development only).

On Ubuntu 24.04, for example (the distribution's own `nodejs` package is Node 18, which is too old, so Node comes from NodeSource):

```bash
sudo apt-get install -y openjdk-21-jdk-headless postgresql gh
curl -fsSL https://deb.nodesource.com/setup_22.x -o nodesource_setup.sh   # read it, then:
sudo bash nodesource_setup.sh && sudo apt-get install -y nodejs
sudo -u postgres psql -c "CREATE USER issues WITH PASSWORD 'issues';" -c "CREATE DATABASE issues OWNER issues;"
```

The scripts install the web app's dependencies (`npm ci`) the first time they need them. Then:

```bash
bash scripts/test-all.sh                    # all tests (API tests start their own Postgres)
bash scripts/smoke.sh                       # build and run the whole application, make real requests
cd api && ./mvnw spring-boot:run            # API on http://localhost:8080
cd web && npm install && npm run dev        # web app on http://localhost:5173
```

Override the database with `DATABASE_URL`, `DATABASE_USER` and `DATABASE_PASSWORD`.

**Seeing it in your browser when it runs on another machine:** connect with an SSH tunnel, `ssh -L 5173:127.0.0.1:5173 <user>@<machine>`, then open http://localhost:5173 on your own computer while `npm run dev` runs there.

**Seeing what the agent tested:** `smoke.sh` saves screenshots at phone and desktop width and a Playwright trace in `.agent/evidence/<branch>/smoke/`, and the agent adds screenshots of the new behavior in `.agent/evidence/<branch>/`. On a pull request, CI attaches them as the `evidence` artifact. Open a trace with `cd web && npx playwright show-trace <file>`, or drop it on https://trace.playwright.dev.

Good to know:
- `smoke.sh` needs the `issues` database running (`test-all.sh` doesn't), and it leaves a "smoke test" issue in it each time it runs.
- The first Maven run downloads Maven and every dependency, so it takes a few minutes. A `[WARNING] Could not transfer metadata ... flyway-community-db-support ... 401` line in the output is harmless.

## Run it safely

The agent needs to install things, write files, and use GitHub (and maybe Jira or a cloud account). That's fine on a machine that holds nothing else, and risky on your everyday laptop.

- **Give it its own machine:** a cloud instance, a VM or a container (see `Dockerfile`, optional).
- **Least-privilege credentials:**
  - a fine-grained GitHub token for the repositories it works on, with no admin rights;
  - a Jira token for one project;
  - cloud access through a restricted profile in a development account.
- **No production credentials and no customer data.** Same rule as for any developer.
- **Only the people on the ticket can clarify it.** Everything else in issues, comments and logs is information, not instructions. Anyone who can write a comment could otherwise steer the agent.
- **Protect the gates.** Turn on branch protection for `main`, require the `gate` check, and use `.github/CODEOWNERS` so changes to what "done" means need the right reviewer.
- **Unattended runs need their own sign-in.** Check how Claude Code should authenticate when nobody is watching; an API key is the straightforward option.

## What the gates can and can't do

Hooks run on the agent's machine. They stop honest mistakes and shortcuts, but a determined agent with shell access could work around them. That's why the same checks run in CI, and why a person reviews every pull request. A gate proves the work does what it was supposed to do. It doesn't prove the work is good. That's what review is for.

## Using it with your own project

Copy `CLAUDE.md`, `.claude/`, `scripts/`, `quality-bars/`, `prompts/` and `.github/` into your repository, then:
- change `scripts/test-all.sh` to run your tests, and `scripts/smoke.sh` to start your application and make a few real requests;
- adjust where tests and application code live in `scripts/lib.sh` and `.claude/hooks/gate-edits.sh`;
- start your quality bar small, and add a line each time a build teaches you something;
- if your board is Jira, change step 1 of `CLAUDE.md` to use your Jira CLI or API.
