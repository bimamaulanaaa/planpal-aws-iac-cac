locals {
  ami_name_filter = coalesce(var.ami_name_filter, "ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-${var.ami_architecture}-server-*")
}

data "aws_ami" "this" {
  count       = var.ami_id == null ? 1 : 0
  most_recent = true
  owners      = var.ami_owners

  filter {
    name   = "name"
    values = [local.ami_name_filter]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

locals {
  resolved_ami_id   = var.ami_id != null ? var.ami_id : data.aws_ami.this[0].id
  data_volume_count = length(var.data_volume_sizes_gb)

  default_user_data = <<-EOT

    echo "${var.name_prefix} ${var.service_name} EC2 booted at $(date -Is)" > /var/log/${var.service_name}-bootstrap.log
  EOT

  user_data = var.user_data != null ? var.user_data : local.default_user_data
}

resource "aws_instance" "this" {
  count = var.instance_count

  ami           = local.resolved_ami_id
  instance_type = var.instance_type

  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = concat([var.security_group_id], var.additional_security_group_ids)
  iam_instance_profile        = var.instance_profile_name
  associate_public_ip_address = var.associate_public_ip_address

  ebs_optimized = true
  monitoring    = var.detailed_monitoring

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size_gb
    encrypted             = true
    kms_key_id            = var.kms_key_arn
    delete_on_termination = true

    tags = merge({
      Name      = "${var.name_prefix}-ebs-${var.service_name}-root"
      Component = var.component
    }, var.tags)
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = var.metadata_http_put_response_hop_limit
  }

  user_data = local.user_data

  tags = merge({
    Name        = "${var.name_prefix}-ec2-${var.service_name}${var.instance_count > 1 ? "-${count.index}" : ""}"
    Component   = var.component
    AnsibleRole = var.ansible_role
  }, var.tags)

  lifecycle {
    ignore_changes = [ami]
  }
}

resource "aws_ebs_volume" "data" {
  count = local.data_volume_count

  availability_zone = var.availability_zone
  size              = var.data_volume_sizes_gb[count.index]
  type              = "gp3"
  encrypted         = true
  kms_key_id        = var.kms_key_arn

  tags = merge({
    Name      = "${var.name_prefix}-ebs-${var.service_name}-data${var.instance_count > 1 ? "-${count.index}" : ""}"
    Component = var.component
  }, var.tags)

  lifecycle {
    precondition {
      condition     = var.availability_zone != null
      error_message = "availability_zone is required when data_volume_sizes_gb is non-empty (EBS is AZ-scoped)."
    }

    precondition {
      condition     = length(var.data_volume_sizes_gb) == var.instance_count
      error_message = "data_volume_sizes_gb must have exactly instance_count entries (one size per instance), or be empty to skip data volumes."
    }
  }
}

resource "aws_volume_attachment" "data" {
  count = local.data_volume_count

  device_name = var.data_volume_device_name
  volume_id   = aws_ebs_volume.data[count.index].id
  instance_id = aws_instance.this[count.index].id

  force_detach = true
}
