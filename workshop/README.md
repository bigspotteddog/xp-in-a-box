# Workshop machines

`classroom.sh` gives each attendee a disposable cloud machine with only Claude Code on it, so
the agent can install whatever it needs (ticket 1) without touching anyone's laptop.

The instructor's run book for the workshop day (dates, payment, the day itself, the bill) is kept privately, outside this repository.

## Before the workshop

1. Create the restricted profile, once. With a profile that can manage IAM (for example `admin`):

   ```
   workshop/aws/create-classroom-role.sh admin us-east-2
   ```

   It creates the IAM role `workshop-classroom` with the policy in `aws/classroom-policy.json`
   and prints a `[profile workshop]` block to add to `~/.aws/config`. That role can only launch
   small Ubuntu machines tagged `workshop` (t3.large or t3.xlarge, IMDSv2, disks up to 50 GB, no
   IAM role on the machine), manage security groups tagged `workshop`, and terminate instances
   tagged `workshop`, in one region. Nothing else in the account. To allow another instance type,
   add it to the policy and run the script again. Also set a budget alert on the account.
2. Write a roster, one short name per line:

   ```
   ana
   bo
   team-3
   ```

3. Launch the machines (an hour before is plenty):

   ```
   AWS_PROFILE=workshop workshop/classroom.sh launch dec-12 roster.txt
   AWS_PROFILE=workshop workshop/classroom.sh status dec-12
   ```

   Run `status` until every machine says `ready` (about 2–3 minutes after launch).
4. Give each attendee their folder from `workshop/out/dec-12/<name>/`: the key `id_ed25519` and
   `CONNECT.txt`. Send them privately, one person each.

## After the workshop

```
AWS_PROFILE=workshop workshop/classroom.sh teardown dec-12
```

Then delete `workshop/out/dec-12/`. If you forget, each machine shuts down and deletes itself
after `MAX_HOURS` (8 by default). The security group stays until teardown runs, but it costs
nothing.

## What each machine is

- Ubuntu 24.04, `t3.large` (2 vCPUs, 8 GB), 30 GB disk. Change with `INSTANCE_TYPE` and `DISK_GB`.
- A user `agent` with passwordless sudo, and Claude Code. Nothing else.
- Only SSH is open. Set `SSH_CIDR` to the room's address for in-person sessions.
- **No AWS role.** Nothing on the machine can reach your AWS account.
- Attendees sign in to Claude and GitHub with their own accounts. Their work lives in their
  own GitHub repository (made from the template), not on the machine.

## Cost

Roughly 8 cents an hour per machine for `t3.large` in US regions, plus a little for disk.
Sixteen machines for a full 8 hours is about $11. Check current prices for your region.

## Settings

| Variable | Default | |
|---|---|---|
| `AWS_PROFILE` | your default | Use `workshop`, the restricted profile |
| `AWS_REGION` | the profile's region, else us-west-2 | Must match the region the role was created for |
| `INSTANCE_TYPE` | t3.large | |
| `DISK_GB` | 30 | |
| `MAX_HOURS` | 8 | Machines delete themselves after this |
| `SSH_CIDR` | 0.0.0.0/0 | Who can connect |
