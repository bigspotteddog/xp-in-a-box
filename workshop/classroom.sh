#!/usr/bin/env bash
# Launch, check and tear down one disposable cloud machine per workshop attendee.
#
#   workshop/classroom.sh launch   <workshop-id> <roster-file>
#   workshop/classroom.sh status   <workshop-id>
#   workshop/classroom.sh teardown <workshop-id>
#
# The roster file has one attendee per line: a short name using letters, digits and dashes
# (for example "ana" or "team-3"). Blank lines and lines starting with # are ignored.
#
# Each machine is Ubuntu 24.04 with a user named "agent" (passwordless sudo) and Claude Code
# installed. Nothing else: setting up the rest is ticket 1. The machines have no AWS role,
# so nothing on them can call AWS. Each one switches itself off and is terminated after
# MAX_HOURS, even if teardown is forgotten.
#
# Settings (environment variables):
#   AWS_PROFILE    the AWS profile to use. Use a separate account for workshops.
#   AWS_REGION     default: the profile's region, else us-west-2
#   INSTANCE_TYPE  default t3.large (2 vCPU, 8 GB: enough for Maven, Postgres and Vite)
#   DISK_GB        default 30
#   MAX_HOURS      default 8; the machine shuts down and is terminated after this
#   SSH_CIDR       who may connect over SSH; default 0.0.0.0/0. Narrow it for in-person rooms.
#
# Output goes to workshop/out/<workshop-id>/: one folder per attendee with their private key
# and a CONNECT.txt to hand them. That folder is ignored by git. Keep it private.

set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
REGION="${AWS_REGION:-$(aws configure get region 2>/dev/null || true)}"
REGION="${REGION:-us-west-2}"
INSTANCE_TYPE="${INSTANCE_TYPE:-t3.large}"
DISK_GB="${DISK_GB:-30}"
MAX_HOURS="${MAX_HOURS:-8}"
SSH_CIDR="${SSH_CIDR:-0.0.0.0/0}"
AMI_PARAM="/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
TAG_KEY="workshop"

die() { echo "error: $*" >&2; exit 1; }
say() { echo "==> $*"; }
aws_() { aws --region "$REGION" --output text "$@"; }

usage() { sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }

check_tools() {
  command -v aws >/dev/null || die "the AWS CLI is not installed"
  command -v ssh-keygen >/dev/null || die "ssh-keygen is not installed"
  aws_ sts get-caller-identity --query Account >/dev/null \
    || die "AWS credentials don't work. Set AWS_PROFILE, or run 'aws sso login'."
}

valid_id() { [[ "$1" =~ ^[a-z0-9][a-z0-9-]{0,30}$ ]] || die "'$1' must be lowercase letters, digits and dashes (max 31)"; }

out_dir() { echo "$HERE/out/$1"; }

# Instances for this workshop that aren't terminated, as: id state name ip
list_instances() {
  # shellcheck disable=SC2016  # the backticks are JMESPath, not shell
  aws_ ec2 describe-instances \
    --filters "Name=tag:$TAG_KEY,Values=$1" \
              "Name=instance-state-name,Values=pending,running,stopping,stopped,shutting-down" \
    --query 'Reservations[].Instances[].[InstanceId,State.Name,Tags[?Key==`student`]|[0].Value,PublicIpAddress]'
}

security_group_id() {
  aws_ ec2 describe-security-groups \
    --filters "Name=group-name,Values=workshop-$1" "Name=tag:$TAG_KEY,Values=$1" \
    --query 'SecurityGroups[0].GroupId' 2>/dev/null | grep -v '^None$' || true
}

user_data() {
  # $1: the attendee's public key
  cat <<EOF
#!/bin/bash
set -euxo pipefail
# Safety net: switch off after ${MAX_HOURS} hours. The instance is launched with
# shutdown behavior "terminate", so switching off deletes it.
shutdown -h +$((MAX_HOURS * 60))

useradd -m -s /bin/bash agent
echo 'agent ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/agent
chmod 440 /etc/sudoers.d/agent
install -d -m 700 -o agent -g agent /home/agent/.ssh
echo '$1' > /home/agent/.ssh/authorized_keys
chown agent:agent /home/agent/.ssh/authorized_keys
chmod 600 /home/agent/.ssh/authorized_keys

# Claude Code, and nothing else. Ticket 1 installs the rest.
sudo -iu agent bash -c 'curl -fsSL https://claude.ai/install.sh | bash'

touch /var/lib/workshop-ready
EOF
}

connect_sheet() {
  # $1 workshop id, $2 student, $3 ip
  cat <<EOF
Your workshop machine (${1})

1. Save the attached key file "id_ed25519" somewhere private, then:

     chmod 600 id_ed25519
     ssh -i id_ed25519 -L 5173:127.0.0.1:5173 agent@${3}

   The -L part lets you see the app: whenever the web app is running on the machine
   (cd web && npm run dev), open http://localhost:5173 in your own browser.

   On Windows, use PowerShell or Windows Terminal; the same command works.

2. On the machine, sign in to Claude:

     claude

   It shows a link. Open it in your own browser, sign in, and paste the code back.

3. Sign in to GitHub:

     claude "Install the GitHub CLI, then run gh auth login for me"

   or install gh yourself and run: gh auth login

4. Get your copy of the workshop repository (you made it from the template before the
   workshop), set it up, and start the first ticket:

     gh repo clone <your-github-name>/<your-repo>
     gh repo clone <your-github-name>/<your-repo> ~/review
     cd <your-repo>
     bash scripts/setup-github.sh
     bash workshop/review-exercise/open-pr.sh
     claude "Pick up the next ready issue."

   ~/review is a second copy, only for guided reviews. The README's "Try it" table
   shows the loop for each ticket.

5. Add your partner as a collaborator so their reviews count:

     gh api -X PUT repos/<your-github-name>/<your-repo>/collaborators/<partner-github-name>

   Your partner accepts at https://github.com/<your-github-name>/<your-repo>/invitations

6. To see what the agent saw: its screenshots and browser trace are in
   .agent/evidence/<branch>/ on the machine, and attached to each pull request as the
   "evidence" artifact (the PR's Checks tab). Open a trace at https://trace.playwright.dev.

This machine is yours for the workshop only. It is deleted at the end of the day
(after ${MAX_HOURS} hours at the latest). Don't put anything on it you want to keep:
push your work to your own GitHub repository.
EOF
}

cmd_launch() {
  local id="$1" roster="$2"
  valid_id "$id"
  [ -f "$roster" ] || die "roster file not found: $roster"
  check_tools

  local out; out="$(out_dir "$id")"
  mkdir -p "$out"
  chmod 700 "$out"

  say "Region $REGION, $INSTANCE_TYPE, ${DISK_GB} GB, terminates after ${MAX_HOURS}h"
  local ami; ami="$(aws_ ssm get-parameters --names "$AMI_PARAM" --query 'Parameters[0].Value')"
  [ -n "$ami" ] && [ "$ami" != "None" ] || die "couldn't find the Ubuntu 24.04 image in $REGION"
  say "Ubuntu 24.04 image: $ami"

  local sg; sg="$(security_group_id "$id")"
  if [ -z "$sg" ]; then
    local vpc; vpc="$(aws_ ec2 describe-vpcs --filters Name=isDefault,Values=true --query 'Vpcs[0].VpcId')"
    [ "$vpc" != "None" ] || die "no default VPC in $REGION"
    sg="$(aws_ ec2 create-security-group --group-name "workshop-$id" --vpc-id "$vpc" \
          --description "Workshop $id: SSH only" \
          --tag-specifications "ResourceType=security-group,Tags=[{Key=$TAG_KEY,Value=$id}]" \
          --query GroupId)"
    aws_ ec2 authorize-security-group-ingress --group-id "$sg" \
      --protocol tcp --port 22 --cidr "$SSH_CIDR" >/dev/null
    say "Created security group $sg (SSH from $SSH_CIDR)"
  else
    say "Using existing security group $sg"
  fi

  local existing; existing="$(list_instances "$id")"
  local launched=""
  local student
  while IFS= read -r student || [ -n "$student" ]; do
    student="$(echo "$student" | tr -d '[:space:]')"
    [ -z "$student" ] && continue
    case "$student" in \#*) continue ;; esac
    valid_id "$student"

    if echo "$existing" | awk '{print $3}' | grep -qx "$student"; then
      say "$student: already has a machine, skipping"
      continue
    fi

    local dir="$out/$student"
    mkdir -p "$dir"
    [ -f "$dir/id_ed25519" ] || ssh-keygen -q -t ed25519 -N "" -C "$id-$student" -f "$dir/id_ed25519"
    user_data "$(cat "$dir/id_ed25519.pub")" > "$dir/user-data.sh"

    local iid
    iid="$(aws_ ec2 run-instances \
      --image-id "$ami" \
      --instance-type "$INSTANCE_TYPE" \
      --security-group-ids "$sg" \
      --associate-public-ip-address \
      --instance-initiated-shutdown-behavior terminate \
      --metadata-options "HttpTokens=required,HttpPutResponseHopLimit=1,HttpEndpoint=enabled" \
      --block-device-mappings "DeviceName=/dev/sda1,Ebs={VolumeSize=$DISK_GB,VolumeType=gp3,DeleteOnTermination=true}" \
      --tag-specifications \
        "ResourceType=instance,Tags=[{Key=$TAG_KEY,Value=$id},{Key=student,Value=$student},{Key=Name,Value=$id-$student}]" \
        "ResourceType=volume,Tags=[{Key=$TAG_KEY,Value=$id},{Key=student,Value=$student}]" \
      --user-data "file://$dir/user-data.sh" \
      --query 'Instances[0].InstanceId')"
    echo "$iid" > "$dir/instance-id"
    say "$student: launched $iid"
    launched="$launched $iid"
  done < "$roster"

  if [ -n "$launched" ]; then
    say "Waiting for the new machines to start..."
    # shellcheck disable=SC2086
    aws_ ec2 wait instance-running --instance-ids $launched
  fi

  write_sheets "$id"
  say "Done. Machines take about 2 more minutes to install Claude Code."
  say "Run '$0 status $id' until every machine says ready, then hand out the folders in $out"
}

write_sheets() {
  local id="$1" out; out="$(out_dir "$1")"
  local iid state student ip
  : > "$out/roster.txt"
  while read -r iid state student ip; do
    [ -z "${iid:-}" ] && continue
    [ -d "$out/$student" ] || continue
    connect_sheet "$id" "$student" "$ip" > "$out/$student/CONNECT.txt"
    printf '%-20s %-20s %-10s %s\n' "$student" "$iid" "$state" "$ip" >> "$out/roster.txt"
  done < <(list_instances "$id")
}

cmd_status() {
  local id="$1"
  valid_id "$id"
  check_tools
  local out; out="$(out_dir "$id")"
  local rows; rows="$(list_instances "$id")"
  [ -n "$rows" ] || { say "No machines for workshop $id"; return 0; }

  printf '%-20s %-20s %-10s %-16s %s\n' STUDENT INSTANCE STATE IP READY
  local iid state student ip ready
  while read -r iid state student ip; do
    ready="-"
    if [ "$state" = running ] && [ -f "$out/$student/id_ed25519" ]; then
      if ssh -n -i "$out/$student/id_ed25519" \
           -o BatchMode=yes -o ConnectTimeout=5 \
           -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$out/known_hosts" \
           "agent@$ip" 'test -f /var/lib/workshop-ready && ~/.local/bin/claude --version' \
           </dev/null >/dev/null 2>&1; then
        ready="ready"
      else
        ready="not yet"
      fi
    fi
    printf '%-20s %-20s %-10s %-16s %s\n' "$student" "$iid" "$state" "$ip" "$ready"
  done <<< "$rows"
  write_sheets "$id"
}

cmd_teardown() {
  local id="$1"
  valid_id "$id"
  check_tools
  local ids; ids="$(list_instances "$id" | awk '{print $1}' | tr '\n' ' ')"
  if [ -n "${ids// /}" ]; then
    say "Terminating: $ids"
    # shellcheck disable=SC2086
    aws_ ec2 terminate-instances --instance-ids $ids >/dev/null
    # shellcheck disable=SC2086
    aws_ ec2 wait instance-terminated --instance-ids $ids
    say "All machines terminated (their disks are deleted with them)"
  else
    say "No machines left for workshop $id"
  fi

  local sg; sg="$(security_group_id "$id")"
  if [ -n "$sg" ]; then
    for _ in 1 2 3 4 5 6; do
      if aws_ ec2 delete-security-group --group-id "$sg" 2>/dev/null; then
        say "Deleted security group $sg"; sg=""; break
      fi
      sleep 10
    done
    [ -z "$sg" ] || echo "warning: couldn't delete security group $sg yet; run teardown again later" >&2
  fi

  say "The keys in $(out_dir "$id") no longer open anything. Delete that folder when you're done with it."
}

[ $# -ge 2 ] || usage
case "$1" in
  launch)   [ $# -eq 3 ] || usage; cmd_launch "$2" "$3" ;;
  status)   cmd_status "$2" ;;
  teardown) cmd_teardown "$2" ;;
  *) usage ;;
esac
