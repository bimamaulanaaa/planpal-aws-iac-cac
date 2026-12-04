mock_provider "aws" {}

variables {
  name_prefix          = "planpal-prod"
  service_name         = "redis"
  component            = "cache"
  ansible_role         = "redis"
  subnet_id            = "subnet-0123456789abcdef0"
  availability_zone    = "ap-southeast-3a"
  security_group_id    = "sg-0123456789abcdef0"
  instance_type        = "t3.small"
  data_volume_sizes_gb = [16]
  kms_key_arn          = "arn:aws:kms:ap-southeast-3:111122223333:key/abcd"
}

run "hardening_invariants" {
  command = plan

  assert {
    condition     = aws_instance.this[0].metadata_options[0].http_tokens == "required"
    error_message = "Instance must enforce IMDSv2 (http_tokens=required)."
  }

  assert {
    condition     = aws_instance.this[0].root_block_device[0].encrypted == true
    error_message = "Root EBS volume must be encrypted."
  }

  assert {
    condition     = aws_instance.this[0].root_block_device[0].kms_key_id == var.kms_key_arn
    error_message = "Root EBS volume must use the provided CMK."
  }

  assert {
    condition     = aws_ebs_volume.data[0].encrypted == true
    error_message = "Data EBS volume must be encrypted."
  }

  assert {
    condition     = aws_ebs_volume.data[0].kms_key_id == var.kms_key_arn
    error_message = "Data EBS volume must use the provided CMK."
  }

  assert {
    condition     = aws_instance.this[0].ebs_optimized == true
    error_message = "Instance must be EBS-optimized."
  }

  assert {
    condition     = aws_instance.this[0].monitoring == true
    error_message = "Instance must have detailed monitoring enabled by default."
  }

  assert {
    condition     = aws_volume_attachment.data[0].device_name == "/dev/sdf"
    error_message = "Data volume must attach at the default /dev/sdf."
  }
}

run "identity_tags" {
  command = plan

  assert {
    condition     = aws_instance.this[0].tags["Name"] == "${var.name_prefix}-ec2-${var.service_name}${var.instance_count > 1 ? "-0" : ""}"
    error_message = "Instance Name tag must derive from name_prefix, service_name and (only for multi-instance) the count index."
  }

  assert {
    condition     = aws_instance.this[0].tags["Component"] == var.component
    error_message = "Instance must carry the Component tag."
  }

  assert {
    condition     = aws_instance.this[0].tags["AnsibleRole"] == var.ansible_role
    error_message = "Instance must carry the AnsibleRole tag for Ansible dynamic inventory."
  }

  assert {
    condition     = !contains(keys(aws_instance.this[0].tags), "Project")
    error_message = "Project must come from provider default_tags, not the module."
  }

  assert {
    condition     = aws_ebs_volume.data[0].tags["Name"] == "${var.name_prefix}-ebs-${var.service_name}-data${var.instance_count > 1 ? "-0" : ""}"
    error_message = "Data volume Name tag must derive from name_prefix, service_name and (only for multi-instance) the count index."
  }

  assert {
    condition     = aws_ebs_volume.data[0].tags["Component"] == var.component
    error_message = "Data volume must carry the Component tag."
  }
}

run "extra_tags_merge" {
  command = plan

  variables {
    tags = { RefactorTag = "ok" }
  }

  assert {
    condition     = aws_instance.this[0].tags["RefactorTag"] == "ok"
    error_message = "var.tags must merge onto the instance tags."
  }

  assert {
    condition     = aws_ebs_volume.data[0].tags["RefactorTag"] == "ok"
    error_message = "var.tags must merge onto the data volume tags."
  }

  assert {
    condition     = aws_instance.this[0].root_block_device[0].tags["RefactorTag"] == "ok"
    error_message = "var.tags must merge onto the root block device tags."
  }

  assert {
    condition     = aws_instance.this[0].tags["AnsibleRole"] == var.ansible_role
    error_message = "Merging var.tags must not drop the existing AnsibleRole tag."
  }
}

run "generic_docker_host_drops_data_volume" {
  command = plan

  variables {
    service_name                = "atlantis"
    component                   = "ci"
    ansible_role                = "atlantis"
    data_volume_sizes_gb        = []
    associate_public_ip_address = true
    user_data                   = "#!/usr/bin/env bash\ndocker run -d runatlantis/atlantis"
  }

  assert {
    condition     = length(aws_ebs_volume.data) == 0
    error_message = "empty data_volume_sizes_gb must create no data volume."
  }

  assert {
    condition     = length(aws_volume_attachment.data) == 0
    error_message = "no data volume means no attachment."
  }

  assert {
    condition     = aws_instance.this[0].associate_public_ip_address == true
    error_message = "associate_public_ip_address must flow through to the instance."
  }

  assert {
    condition     = aws_instance.this[0].user_data != null
    error_message = "custom user_data must be set on the instance."
  }
}

run "additional_security_groups_attach" {
  command = plan

  variables {
    additional_security_group_ids = ["sg-aaaa1111", "sg-bbbb2222"]
  }

  assert {
    condition     = contains(aws_instance.this[0].vpc_security_group_ids, var.security_group_id)
    error_message = "primary security_group_id must remain attached."
  }

  assert {
    condition     = contains(aws_instance.this[0].vpc_security_group_ids, "sg-aaaa1111") && contains(aws_instance.this[0].vpc_security_group_ids, "sg-bbbb2222")
    error_message = "additional_security_group_ids must attach alongside the primary SG."
  }
}

run "data_volume_uses_custom_device_and_size" {
  command = plan

  variables {
    data_volume_sizes_gb    = [24]
    data_volume_device_name = "/dev/sdh"
  }

  assert {
    condition     = aws_volume_attachment.data[0].device_name == "/dev/sdh"
    error_message = "data_volume_device_name must drive the attachment device."
  }

  assert {
    condition     = aws_ebs_volume.data[0].size == 24
    error_message = "data_volume_sizes_gb must drive the volume size."
  }
}

run "scales_to_multiple_instances" {
  command = plan

  variables {
    instance_count       = 2
    data_volume_sizes_gb = []
  }

  assert {
    condition     = length(aws_instance.this) == 2
    error_message = "instance_count = 2 must launch two instances via count."
  }

  assert {
    condition     = length(aws_ebs_volume.data) == 0
    error_message = "empty data_volume_sizes_gb must create no data volumes regardless of instance_count."
  }
}

run "per_instance_data_volumes_with_distinct_sizes" {
  command = plan

  variables {
    instance_count       = 2
    data_volume_sizes_gb = [16, 32]
  }

  assert {
    condition     = length(aws_ebs_volume.data) == 2
    error_message = "one data volume per instance must be created when sizes are supplied."
  }

  assert {
    condition     = aws_ebs_volume.data[0].size == 16 && aws_ebs_volume.data[1].size == 32
    error_message = "each instance's data volume must take its own size from data_volume_sizes_gb."
  }
}

run "data_volume_count_must_match_instance_count" {
  command = plan

  variables {
    instance_count       = 2
    data_volume_sizes_gb = [16]
  }

  expect_failures = [
    aws_ebs_volume.data,
  ]
}

run "data_volume_requires_availability_zone" {
  command = plan

  variables {
    data_volume_sizes_gb = [16]
    availability_zone    = null
  }

  expect_failures = [
    aws_ebs_volume.data,
  ]
}

run "ami_id_override" {
  command = plan

  variables {
    ami_id = "ami-0123456789abcdef0"
  }

  assert {
    condition     = aws_instance.this[0].ami == "ami-0123456789abcdef0"
    error_message = "Setting ami_id must pin the instance AMI to that id."
  }
}

run "apply_computes_instance_and_volume" {
  command = apply

  variables {
    ami_id = "ami-0123456789abcdef0"
  }

  assert {
    condition     = length(aws_instance.this[0].id) > 0
    error_message = "applied instance must expose a non-empty id."
  }

  assert {
    condition     = length(aws_instance.this[0].arn) > 0
    error_message = "applied instance must expose a non-empty arn."
  }

  assert {
    condition     = aws_instance.this[0].tags["Name"] == "${var.name_prefix}-ec2-${var.service_name}${var.instance_count > 1 ? "-0" : ""}"
    error_message = "applied instance Name tag must derive from name_prefix, service_name and (only for multi-instance) the count index."
  }

  assert {
    condition     = length(aws_ebs_volume.data[0].id) > 0
    error_message = "applied data volume must expose a non-empty id."
  }

  assert {
    condition     = aws_volume_attachment.data[0].volume_id == aws_ebs_volume.data[0].id
    error_message = "applied volume attachment must bind the data volume id."
  }

  assert {
    condition     = length(output.data_volume_ids) > 0
    error_message = "data_volume_ids output must be populated after apply."
  }
}

run "default_architecture_filter_is_amd64" {
  command = plan

  assert {
    condition     = output.ami_name_filter == "ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"
    error_message = "Default (ami_name_filter=null, ami_architecture=amd64) must resolve the byte-identical legacy amd64 filter."
  }
}

run "arm64_architecture_filter" {
  command = plan

  variables {
    ami_architecture = "arm64"
  }

  assert {
    condition     = output.ami_name_filter == "ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-arm64-server-*"
    error_message = "ami_architecture=arm64 must derive the arm64 Ubuntu 24.04 AMI filter."
  }

  assert {
    condition     = strcontains(output.ami_name_filter, "arm64")
    error_message = "Resolved AMI filter must target arm64 when ami_architecture=arm64."
  }
}

run "rejects_invalid_architecture" {
  command = plan

  variables {
    ami_architecture = "x86_64"
  }

  expect_failures = [
    var.ami_architecture,
  ]
}

run "rejects_empty_name_prefix" {
  command = plan

  variables {
    name_prefix = "   "
  }

  expect_failures = [
    var.name_prefix,
  ]
}

run "rejects_invalid_service_name" {
  command = plan

  variables {
    service_name = "Redis_Cache"
  }

  expect_failures = [
    var.service_name,
  ]
}

run "imdsv2_hop_limit_enforced" {
  command = plan

  assert {
    condition     = aws_instance.this[0].metadata_options[0].http_put_response_hop_limit == 1
    error_message = "IMDS hop limit must be pinned to 1 so tokens cannot escape the instance."
  }

  assert {
    condition     = aws_instance.this[0].metadata_options[0].http_endpoint == "enabled"
    error_message = "The instance metadata endpoint must stay enabled."
  }
}

run "root_and_data_volumes_are_gp3" {
  command = plan

  assert {
    condition     = aws_instance.this[0].root_block_device[0].volume_type == "gp3"
    error_message = "Root volume must be gp3."
  }

  assert {
    condition     = aws_ebs_volume.data[0].type == "gp3"
    error_message = "Data volume must be gp3."
  }
}

run "encryption_stays_on_with_aws_managed_key" {
  command = plan

  variables {
    kms_key_arn = null
  }

  assert {
    condition     = aws_instance.this[0].root_block_device[0].encrypted == true
    error_message = "Root volume must stay encrypted even without a CMK (AWS-managed key)."
  }

  assert {
    condition     = aws_ebs_volume.data[0].encrypted == true
    error_message = "Data volume must stay encrypted even without a CMK (AWS-managed key)."
  }
}

run "monitoring_can_be_disabled" {
  command = plan

  variables {
    detailed_monitoring = false
  }

  assert {
    condition     = aws_instance.this[0].monitoring == false
    error_message = "detailed_monitoring = false must turn off detailed monitoring."
  }
}

run "instances_with_identical_data_volume_sizes" {
  command = plan

  variables {
    instance_count       = 2
    data_volume_sizes_gb = [16, 16]
  }

  assert {
    condition     = length(aws_ebs_volume.data) == 2
    error_message = "two instances with two sizes must create two data volumes."
  }

  assert {
    condition     = aws_ebs_volume.data[0].size == 16 && aws_ebs_volume.data[1].size == 16
    error_message = "both data volumes must take the identical 16 GB size."
  }
}

run "plans_without_instance_profile" {
  command = plan

  assert {
    condition     = length(aws_instance.this) == 1
    error_message = "the module must plan without an instance_profile_name supplied (the input is optional)."
  }
}

run "instance_profile_attaches_when_set" {
  command = plan

  variables {
    instance_profile_name = "planpal-prod-instance-profile-redis"
  }

  assert {
    condition     = aws_instance.this[0].iam_instance_profile == "planpal-prod-instance-profile-redis"
    error_message = "a supplied instance_profile_name must attach to the instance."
  }
}

run "observability_host_sizing_and_hardening" {
  command = plan

  variables {
    service_name         = "observability"
    component            = "observability"
    ansible_role         = "observability"
    instance_type        = "t3.medium"
    root_volume_size_gb  = 20
    data_volume_sizes_gb = [50]
    detailed_monitoring  = false
  }

  assert {
    condition     = aws_instance.this[0].instance_type == "t3.medium"
    error_message = "observability host must use the t3.medium instance type."
  }

  assert {
    condition     = aws_instance.this[0].root_block_device[0].volume_size == 20
    error_message = "observability root volume must be 20 GB."
  }

  assert {
    condition     = aws_ebs_volume.data[0].size == 50
    error_message = "observability data volume must be 50 GB for TSDB + Loki + Tempo."
  }

  assert {
    condition     = aws_instance.this[0].tags["Component"] == "observability"
    error_message = "observability host must carry the observability Component tag."
  }

  assert {
    condition     = aws_instance.this[0].tags["AnsibleRole"] == "observability"
    error_message = "observability host must carry the observability AnsibleRole tag for Ansible dynamic inventory."
  }

  assert {
    condition     = aws_instance.this[0].monitoring == false
    error_message = "observability host must keep detailed monitoring off."
  }

  assert {
    condition     = aws_instance.this[0].metadata_options[0].http_tokens == "required"
    error_message = "observability host must enforce IMDSv2 (http_tokens=required)."
  }

  assert {
    condition     = aws_instance.this[0].root_block_device[0].encrypted == true
    error_message = "observability root volume must be encrypted."
  }

  assert {
    condition     = aws_ebs_volume.data[0].encrypted == true
    error_message = "observability data volume must be encrypted."
  }
}
