# Environment ticket: resumable machines

Written by the team on 2026-12-04, from how the author's agent fleet works: each developer's
machine shuts down when its work is done or after a time limit, and when review findings come
back, it starts again from the same disk, exactly where it left off. Workshop machines stay on
for the whole session, so this isn't needed for the workshop day. It's for people using this
repository after the workshop, where review can take hours or days.

This ticket lives in `workshop/tickets/`, not `tickets/`, so `scripts/setup-github.sh` doesn't
create it for every attendee. To use it, create the issue by hand and label it `ready`.

It changes files the agent normally leaves alone (`workshop/classroom.sh`,
`workshop/aws/classroom-policy.json`, the README and the run book). That's allowed because this
is a team-written ticket asking for exactly that change.

**Title:** Make cloud machines resumable, so review findings are addressed where the work left off

**Story:** As a developer whose pull request is waiting for review, I want my agent's machine to
stop while it waits and start again exactly where it left off when the review comes back, so that
I don't pay for an idle machine and the agent doesn't have to set everything up and relearn the
work from scratch.

**Acceptance criteria**
1. A machine stops instead of being deleted when its time limit runs out. The limit has a
   default and can be extended per machine (for example `classroom.sh extend <workshop> <name> <hours>`).
2. `classroom.sh stop <workshop> [name]` stops machines and keeps their disks. `classroom.sh resume
   <workshop> <name>` starts one again and prints its new address and connection command.
3. After a resume, everything on the disk is as it was: the repository and its branch, installed
   tools, build caches, the database, and the agent's session history, so `claude --continue`
   picks up the same conversation. Prove it by stopping a machine partway through a ticket,
   resuming it, and finishing the ticket.
4. `classroom.sh status` shows stopped machines, and roughly what their kept disks cost per month.
5. `classroom.sh teardown` still deletes everything, stopped machines and their disks included.
6. The restricted AWS role can stop and start machines tagged `workshop`, and still nothing else.
   `workshop/aws/create-classroom-role.sh` applies the updated policy.
7. The workshop's own behavior doesn't change unless asked: by default a workshop machine still
   deletes itself at the end of the day.
8. The README and the run book explain when to stop, resume and tear down, and how long to keep
   stopped machines.

**Notes**
- Two ways to do it:
  - stop and start the same machine (simplest; the address changes, the disk stays);
  - keep the disk and attach it to a new machine, as the author's fleet does. This allows changing
    the machine type or image in between, at the cost of more moving parts.

  Compare them in your readiness comment and recommend one.
- Ask before deciding how long stopped machines are kept, since kept disks cost money (roughly
  $2–3 a month for 30 GB).
- The SSH keys in `workshop/out/` must survive a stop, and must still be deleted on teardown.
