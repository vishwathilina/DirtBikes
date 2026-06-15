locals {
  name_prefix = "${var.project_name}-${var.environment}"

  azs = slice(data.aws_availability_zones.available.names, 0, 2)

  public_subnet_cidrs = [
    cidrsubnet(var.vpc_cidr, 8, 0),
    cidrsubnet(var.vpc_cidr, 8, 1),
  ]

  enable_ssh   = var.key_name != "" && var.ssh_cidr != ""
  enable_https = var.acm_certificate_arn != ""

  common_tags = {
    Name = local.name_prefix
  }
}
