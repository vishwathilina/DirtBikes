output "vpc_id" {
  description = "VPC ID."
  value       = aws_vpc.main.id
}

output "alb_dns_name" {
  description = "Public ALB DNS name (use this as APP_API_URL host)."
  value       = aws_lb.api.dns_name
}

output "alb_url" {
  description = "Base HTTP(S) URL for the API via ALB."
  value       = local.enable_https ? "https://${aws_lb.api.dns_name}" : "http://${aws_lb.api.dns_name}"
}

output "backend_public_ip" {
  description = "Elastic IP of the backend instance (ops / SSM alternative)."
  value       = aws_eip.backend.public_ip
}

output "backend_instance_id" {
  description = "EC2 instance ID (used by Jenkins CD + SSM deploy)."
  value       = aws_instance.backend.id
}

output "backend_security_group_id" {
  description = "Backend security group ID."
  value       = aws_security_group.backend.id
}

output "ecr_repository_url" {
  description = "ECR repository URL for the API image."
  value       = aws_ecr_repository.api.repository_url
}

output "ecr_repository_name" {
  description = "ECR repository name."
  value       = aws_ecr_repository.api.name
}

output "ssm_parameter_path" {
  description = "SSM path prefix for runtime secrets."
  value       = var.ssm_parameter_path
}

output "cloudwatch_log_group" {
  description = "CloudWatch log group for the API container."
  value       = aws_cloudwatch_log_group.backend.name
}
