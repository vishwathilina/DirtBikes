terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.40"
    }
  }

  # Partial config — pass real values via:
  #   terraform init -backend-config=backend.hcl
  # See backend.hcl.example (create bucket/lock table with bootstrap/ first).
  backend "s3" {}
}
