data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

resource "aws_cloudwatch_log_group" "backend" {
  name              = "/${var.project_name}/${var.environment}/api"
  retention_in_days = var.environment == "production" ? 30 : 14
}

resource "aws_instance" "backend" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public[0].id
  vpc_security_group_ids = [aws_security_group.backend.id]
  iam_instance_profile   = aws_iam_instance_profile.backend.name
  key_name               = local.enable_ssh ? var.key_name : null

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size_gb
    encrypted             = true
    delete_on_termination = true
  }

  user_data = base64encode(templatefile("${path.module}/user_data.sh", {
    app_dir           = var.app_dir
    app_port          = var.app_port
    container_name    = var.container_name
    aws_region        = var.aws_region
    ecr_registry      = "${data.aws_caller_identity.current.account_id}.dkr.ecr.${var.aws_region}.amazonaws.com"
    ecr_repository    = aws_ecr_repository.api.name
    ssm_path          = var.ssm_parameter_path
    log_group         = aws_cloudwatch_log_group.backend.name
    desired_image_uri = var.desired_image_uri
  }))

  tags = { Name = "${local.name_prefix}-backend" }

  lifecycle {
    ignore_changes = [ami, user_data]
  }
}

resource "aws_eip" "backend" {
  domain   = "vpc"
  instance = aws_instance.backend.id

  tags = { Name = "${local.name_prefix}-backend-eip" }

  depends_on = [aws_internet_gateway.main]
}
