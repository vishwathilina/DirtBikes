#!/bin/bash
set -euo pipefail

APP_DIR="${app_dir}"
APP_PORT="${app_port}"
CONTAINER_NAME="${container_name}"
AWS_REGION="${aws_region}"
ECR_REGISTRY="${ecr_registry}"
ECR_REPOSITORY="${ecr_repository}"
SSM_PATH="${ssm_path}"
LOG_GROUP="${log_group}"
DESIRED_IMAGE_URI="${desired_image_uri}"

dnf update -y
dnf install -y docker awscli jq
systemctl enable --now docker
usermod -aG docker ec2-user

# Docker logging → CloudWatch
mkdir -p /etc/docker
cat >/etc/docker/daemon.json <<EOF
{
  "log-driver": "awslogs",
  "log-opts": {
    "awslogs-region": "$${AWS_REGION}",
    "awslogs-group": "$${LOG_GROUP}",
    "awslogs-create-group": "false",
    "tag": "{{.Name}}"
  }
}
EOF
systemctl restart docker

mkdir -p "$${APP_DIR}"
chown ec2-user:ec2-user "$${APP_DIR}"

cat >"$${APP_DIR}/deploy.sh" <<'DEPLOY'
#!/bin/bash
set -euo pipefail

APP_DIR="__APP_DIR__"
APP_PORT="__APP_PORT__"
CONTAINER_NAME="__CONTAINER_NAME__"
AWS_REGION="__AWS_REGION__"
ECR_REGISTRY="__ECR_REGISTRY__"
SSM_PATH="__SSM_PATH__"

IMAGE_URI="$${1:-}"
if [[ -z "$${IMAGE_URI}" ]]; then
  echo "Usage: $${0} <ecr-image-uri>" >&2
  exit 1
fi

echo "==> Logging into ECR"
aws ecr get-login-password --region "$${AWS_REGION}" \
  | docker login --username AWS --password-stdin "$${ECR_REGISTRY}"

echo "==> Fetching secrets from SSM path $${SSM_PATH}"
ENV_FILE="$${APP_DIR}/.env"
: >"$${ENV_FILE}"
chmod 600 "$${ENV_FILE}"

PARAMS_JSON="$(aws ssm get-parameters-by-path \
  --path "$${SSM_PATH}" \
  --recursive \
  --with-decryption \
  --region "$${AWS_REGION}" \
  --output json)"

echo "$${PARAMS_JSON}" | jq -r '.Parameters[] | "\(.Name|split("/")[-1])=\(.Value)"' >>"$${ENV_FILE}"

# Ensure production defaults
grep -q '^NODE_ENV=' "$${ENV_FILE}" || echo "NODE_ENV=production" >>"$${ENV_FILE}"
grep -q '^PORT=' "$${ENV_FILE}" || echo "PORT=$${APP_PORT}" >>"$${ENV_FILE}"

echo "==> Pulling $${IMAGE_URI}"
docker pull "$${IMAGE_URI}"

echo "==> Restarting container $${CONTAINER_NAME}"
docker rm -f "$${CONTAINER_NAME}" 2>/dev/null || true

docker run -d \
  --name "$${CONTAINER_NAME}" \
  --restart unless-stopped \
  --env-file "$${ENV_FILE}" \
  -p "$${APP_PORT}:$${APP_PORT}" \
  "$${IMAGE_URI}"

echo "==> Running Prisma migrations"
docker exec "$${CONTAINER_NAME}" npx prisma migrate deploy

echo "==> Deploy complete"
docker ps --filter "name=$${CONTAINER_NAME}"
DEPLOY

# Fill placeholders in deploy.sh (user_data template uses $${} for shell; __X__ for sed)
sed -i \
  -e "s|__APP_DIR__|$${APP_DIR}|g" \
  -e "s|__APP_PORT__|$${APP_PORT}|g" \
  -e "s|__CONTAINER_NAME__|$${CONTAINER_NAME}|g" \
  -e "s|__AWS_REGION__|$${AWS_REGION}|g" \
  -e "s|__ECR_REGISTRY__|$${ECR_REGISTRY}|g" \
  -e "s|__SSM_PATH__|$${SSM_PATH}|g" \
  "$${APP_DIR}/deploy.sh"

chmod 755 "$${APP_DIR}/deploy.sh"
chown ec2-user:ec2-user "$${APP_DIR}/deploy.sh"

# Optional first boot deploy when image URI is provided at apply time
if [[ -n "$${DESIRED_IMAGE_URI}" ]]; then
  "$${APP_DIR}/deploy.sh" "$${DESIRED_IMAGE_URI}" || true
fi

echo "Bootstrap complete for $${ECR_REPOSITORY}"
