#!/usr/bin/env bash
# Deploy a new API image to the EC2 host via AWS Systems Manager.
# Usage:
#   ./infra/scripts/ssm-deploy.sh <instance-id> <image-uri> [region] [app-dir]
set -euo pipefail

INSTANCE_ID="${1:?instance id required}"
IMAGE_URI="${2:?image uri required}"
AWS_REGION="${3:-us-east-1}"
APP_DIR="${4:-/opt/oldtrailbikes}"

COMMAND_ID="$(aws ssm send-command \
  --instance-ids "${INSTANCE_ID}" \
  --document-name "AWS-RunShellScript" \
  --comment "Deploy ${IMAGE_URI}" \
  --parameters "commands=[\"${APP_DIR}/deploy.sh ${IMAGE_URI}\"]" \
  --region "${AWS_REGION}" \
  --query 'Command.CommandId' \
  --output text)"

echo "SSM CommandId=${COMMAND_ID}"

for _ in $(seq 1 60); do
  STATUS="$(aws ssm get-command-invocation \
    --command-id "${COMMAND_ID}" \
    --instance-id "${INSTANCE_ID}" \
    --region "${AWS_REGION}" \
    --query 'Status' \
    --output text 2>/dev/null || echo Pending)"

  case "${STATUS}" in
    Success)
      aws ssm get-command-invocation \
        --command-id "${COMMAND_ID}" \
        --instance-id "${INSTANCE_ID}" \
        --region "${AWS_REGION}" \
        --query '[StandardOutputContent,StandardErrorContent]' \
        --output text
      echo "Deploy succeeded"
      exit 0
      ;;
    Failed|Cancelled|TimedOut)
      aws ssm get-command-invocation \
        --command-id "${COMMAND_ID}" \
        --instance-id "${INSTANCE_ID}" \
        --region "${AWS_REGION}" \
        --query '[Status,StandardOutputContent,StandardErrorContent]' \
        --output text
      echo "Deploy failed: ${STATUS}" >&2
      exit 1
      ;;
    *)
      sleep 5
      ;;
  esac
done

echo "Timed out waiting for SSM deploy" >&2
exit 1
