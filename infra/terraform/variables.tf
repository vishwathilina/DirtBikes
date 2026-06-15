variable "aws_region" {
  type        = string
  description = "AWS region."
  default     = "us-east-1"
}

variable "project_name" {
  type        = string
  description = "Short project name used in resource names."
  default     = "oldtrailbikes"
}

variable "environment" {
  type        = string
  description = "Environment name (e.g. staging, production)."
  default     = "production"

  validation {
    condition     = contains(["staging", "production"], var.environment)
    error_message = "environment must be staging or production."
  }
}

variable "vpc_cidr" {
  type        = string
  description = "CIDR for the application VPC."
  default     = "10.40.0.0/16"
}

variable "instance_type" {
  type        = string
  description = "EC2 instance type for the API host."
  default     = "t3.small"
}

variable "key_name" {
  type        = string
  description = "Optional existing EC2 key pair. Leave empty to use SSM Session Manager only."
  default     = ""
}

variable "ssh_cidr" {
  type        = string
  description = "CIDR allowed to SSH when key_name is set. Prefer your office/VPN IP."
  default     = ""
}

variable "app_port" {
  type        = number
  description = "Container/host port the backend listens on."
  default     = 4000
}

variable "app_dir" {
  type        = string
  description = "Directory on the instance for app scripts and env file."
  default     = "/opt/oldtrailbikes"
}

variable "container_name" {
  type        = string
  description = "Docker container name."
  default     = "oldtrailbikes-api"
}

variable "health_check_path" {
  type        = string
  description = "ALB health check path."
  default     = "/api/v1/health"
}

variable "acm_certificate_arn" {
  type        = string
  description = "Optional ACM certificate ARN in this region. When set, HTTPS (443) is enabled and HTTP redirects to HTTPS."
  default     = ""
}

variable "desired_image_uri" {
  type        = string
  description = "Optional initial container image URI (ECR). Leave empty; Jenkins CD sets this at deploy time."
  default     = ""
}

variable "ssm_parameter_path" {
  type        = string
  description = "SSM Parameter Store path prefix for runtime secrets (SecureString params created outside Terraform)."
  default     = "/oldtrailbikes/production"
}

variable "allowed_ingress_cidrs" {
  type        = list(string)
  description = "CIDRs allowed to reach the ALB (use [\"0.0.0.0/0\"] for public internet)."
  default     = ["0.0.0.0/0"]
}

variable "root_volume_size_gb" {
  type        = number
  description = "EBS root volume size."
  default     = 30
}

variable "tags" {
  type        = map(string)
  description = "Extra tags applied to all resources."
  default     = {}
}
