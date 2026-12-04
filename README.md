# Agent SDLC starter

A coding agent working the way a good developer on your team works: it asks its questions on the ticket before starting, writes a failing test before any code, proves the work in the running app, and opens a pull request that a person reviews.

Nothing here needs a special platform. It's [Claude Code](https://docs.claude.com/en/docs/claude-code/overview), a ticket board (GitHub Issues), Git, and a few small scripts. The point is to show what you can already do with tools you probably have.

## What's in it

| Piece | What it does | Where |
|---|---|---|
| Instructions | The workflow: readiness check, failing test first, build, verify, evidence, PR | `CLAUDE.md` |
| Readiness check | The agent posts its understanding and questions on the issue before starting. If anything is unclear, it labels the issue `questions` and stops. A person answers and moves it back to `ready`. | `CLAUDE.md`, `prompts/readiness-comment.md` |
| RED check | New tests must fail and old tests must pass before implementation. Editing `src/` is blocked until it does. | `scripts/red-check.sh`, `.claude/hooks/gate-edits.sh` |
| Done gate | The agent can't end its turn with unfinished ticket work: tests, a running-app smoke check and a complete evidence file must all pass. After three rejections it stops and escalates on the ticket. | `scripts/done-check.sh`, `.claude/hooks/done-gate.sh` |
| Quality bar | What any good app of this kind must do, beyond the ticket's acceptance criteria. Grows as builds teach you things. | `quality-bars/general.md` |
| CI gate | The same checks on GitHub, where the agent can't skip them, plus evidence required in the PR description. | `.github/workflows/gate.yml` |
| Retrospective | One question at the end of each session. The team decides what to change. | `prompts/retrospective.md` |
| Sample app | A tiny issue tracker to practice on, with one sample ticket. | `src/`, `public/`, `test/`, `tickets/` |

The instructions ask. The hooks and CI enforce.

## Try it

1. Create a repository from this one and clone it.
2. Create labels: `ready`, `questions`, `in-progress`, `in-review`.
3. Create an issue from `tickets/001-close-an-issue.md` and label it `ready`.
4. Start Claude Code in the repo and say: *"Pick up the next ready issue."*
5. Answer its questions on the issue and move it back to `ready`. Say *"Pick up the next ready issue"* again.
6. Review the pull request it opens, the way you'd review a colleague's.
7. At the end, ask the retrospective question.

## Run it safely

The agent needs to install things, write files, and use GitHub (and maybe Jira or a cloud account). That's fine on a machine that holds nothing else, and risky on your everyday laptop.

- **Give it its own machine:** a container (see `Dockerfile`, optional), a VM, or a cloud host.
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

Replace the sample app, then:
- point `scripts/smoke.sh` at your app's real start command and a few real requests;
- set the test command in `package.json` (or change the scripts to call your test runner);
- start your quality bar small, and add a line each time a build teaches you something;
- if your board is Jira, change step 1 of `CLAUDE.md` to use your Jira CLI or API.
