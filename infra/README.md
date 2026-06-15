# Terraform / infra ops guide
#
# Pipelines
#   1) jenkins/Jenkinsfile.ci  — build, lint, SonarQube, Trivy, ECR push
#   2) jenkins/Jenkinsfile.cd  — terraform provision + SSM deploy
#
# Bootstrap (once per AWS account)
#   cd infra/terraform/bootstrap
#   terraform init
#   terraform apply -var='state_bucket_name=YOUR_UNIQUE_BUCKET'
#   → copy outputs into ../backend.hcl
#
# App stack
#   cd infra/terraform
#   cp backend.hcl.example backend.hcl          # fill bucket/table
#   cp terraform.tfvars.example terraform.tfvars
#   terraform init -backend-config=backend.hcl
#   terraform plan -var-file=terraform.tfvars
#
# Secrets (create before first deploy)
#   aws ssm put-parameter --name /oldtrailbikes/production/DATABASE_URL --type SecureString --value '...'
#   aws ssm put-parameter --name /oldtrailbikes/production/JWT_ACCESS_SECRET --type SecureString --value '...'
#   aws ssm put-parameter --name /oldtrailbikes/production/JWT_REFRESH_SECRET --type SecureString --value '...'
#   aws ssm put-parameter --name /oldtrailbikes/production/CORS_ORIGINS --type String --value 'https://your-frontend'
#   # plus optional REDIS_URL, CLOUDINARY_*, BREVO_*, PAYHERE_*, APP_BASE_URL, APP_API_URL
#
# Jenkins credentials
#   aws-deploy  — AWS access key used by both pipelines
#   SonarQube server id "SonarQube"
#   NodeJS tool "Node20"
