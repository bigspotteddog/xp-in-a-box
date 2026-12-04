#!/usr/bin/env bash
# Create (or update) the restricted IAM role that workshop/classroom.sh runs as, and print the
# AWS CLI profile to use it. Run it once, with a profile that can manage IAM.
#
#   workshop/aws/create-classroom-role.sh <admin-profile> <region>
#   e.g. workshop/aws/create-classroom-role.sh admin us-east-2
#
# The role can only: look things up, launch small Ubuntu machines that carry a "workshop" tag
# (IMDSv2 required, t3.large or t3.xlarge, disks up to 50 GB, no IAM role attached), manage
# security groups tagged "workshop", and terminate instances tagged "workshop". In one region.
# It can't touch anything else in the account. See classroom-policy.json.
set -euo pipefail

ROLE="workshop-classroom"
[ $# -eq 2 ] || { sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
SOURCE_PROFILE="$1"
REGION="$2"
HERE="$(cd "$(dirname "$0")" && pwd)"

[[ "$REGION" =~ ^[a-z]{2}-[a-z]+-[0-9]$ ]] || { echo "error: '$REGION' doesn't look like a region" >&2; exit 1; }
ACCOUNT="$(aws sts get-caller-identity --profile "$SOURCE_PROFILE" --query Account --output text)"
echo "==> Account $ACCOUNT, region $REGION, using profile $SOURCE_PROFILE"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

sed -e "s/\${REGION}/$REGION/g" -e "s/\${ACCOUNT}/$ACCOUNT/g" "$HERE/classroom-policy.json" > "$tmp/policy.json"
cat > "$tmp/trust.json" <<EOF
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": { "AWS": "arn:aws:iam::$ACCOUNT:root" },
    "Action": "sts:AssumeRole"
  }]
}
EOF

iam() { aws iam --profile "$SOURCE_PROFILE" "$@"; }

if iam get-role --role-name "$ROLE" >/dev/null 2>&1; then
  iam update-assume-role-policy --role-name "$ROLE" --policy-document "file://$tmp/trust.json"
  echo "==> Updated role $ROLE"
else
  iam create-role --role-name "$ROLE" \
    --description "Workshop machines only: launch, tag and terminate EC2 instances tagged workshop" \
    --assume-role-policy-document "file://$tmp/trust.json" \
    --max-session-duration 14400 \
    --tags Key=workshop,Value=classroom-role >/dev/null
  echo "==> Created role $ROLE"
fi
iam put-role-policy --role-name "$ROLE" --policy-name classroom --policy-document "file://$tmp/policy.json"
echo "==> Attached the classroom policy"

cat <<EOF

Add this to ~/.aws/config:

[profile workshop]
role_arn = arn:aws:iam::$ACCOUNT:role/$ROLE
source_profile = $SOURCE_PROFILE
region = $REGION

Then check it:

  AWS_PROFILE=workshop aws sts get-caller-identity

and use AWS_PROFILE=workshop with workshop/classroom.sh. Also set AWS_REGION=$REGION,
or remove AWS_REGION from your shell so the profile's region is used.
EOF
