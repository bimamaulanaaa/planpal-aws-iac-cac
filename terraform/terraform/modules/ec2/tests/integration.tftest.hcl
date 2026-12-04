provider "aws" {
  region = "ap-southeast-3"
}

variables {
  name_prefix           = "planpal-dev"
  service_name          = "redis"
  component             = "cache"
  ansible_role          = "redis"
  instance_type         = "t3.small"
  data_volume_sizes_gb  = [16]
  instance_profile_name = null
}

run "setup" {
  module {
    source = "./tests/setup"
  }

  variables {
    name = "g8-ec2-itest-${formatdate("YYYYMMDDhhmmss", timestamp())}"
  }
}

run "ec2_provisioned" {
  command = apply

  variables {
    subnet_id         = run.setup.subnet_id
    availability_zone = run.setup.availability_zone
    security_group_id = run.setup.security_group_id
  }

  assert {
    condition     = can(regex("^i-", output.instance_ids[0]))
    error_message = "instance_ids output should expose a valid EC2 instance id"
  }

  assert {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+\\.[0-9]+$", output.private_ips[0]))
    error_message = "private_ips output should expose a valid IPv4 address"
  }

  assert {
    condition     = can(regex("^ami-", output.ami_id))
    error_message = "ami_id output should resolve to a real AMI id"
  }
}

run "data_volume_attached" {
  command = apply

  variables {
    subnet_id         = run.setup.subnet_id
    availability_zone = run.setup.availability_zone
    security_group_id = run.setup.security_group_id
  }

  assert {
    condition     = length(output.data_volume_ids) > 0 && can(regex("^vol-", output.data_volume_ids[0]))
    error_message = "data_volume_ids should expose a valid EBS volume id when data_volume_sizes_gb is non-empty"
  }

  assert {
    condition     = aws_volume_attachment.data[0].instance_id == aws_instance.this[0].id
    error_message = "data volume should be attached to the launched instance"
  }
}

run "instance_hardening_applied" {
  command = apply

  variables {
    subnet_id         = run.setup.subnet_id
    availability_zone = run.setup.availability_zone
    security_group_id = run.setup.security_group_id
  }

  assert {
    condition     = aws_instance.this[0].metadata_options[0].http_tokens == "required"
    error_message = "applied instance must enforce IMDSv2 (http_tokens = required)."
  }

  assert {
    condition     = aws_instance.this[0].root_block_device[0].encrypted == true
    error_message = "applied instance root volume must be encrypted."
  }
}
