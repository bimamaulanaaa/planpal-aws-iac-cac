provider "aws" {
  region = "ap-southeast-3"
}

variables {
  name_prefix = "g8-pp-test-${formatdate("YYYYMMDDhhmmss", timestamp())}"

  network = {
    vpc_id = "vpc-aaaaaaaaaaaaaaaaa"
    private_subnet_ids = [
      "subnet-aaaaaaaaaaaaaaaaa",
      "subnet-bbbbbbbbbbbbbbbbb",
    ]
    security_group_ids = ["sg-ccccccccccccccccc"]
  }

  instance_config = {
    ami_id        = "ami-0123456789abcdef0"
    instance_type = "t3.small"
  }

  asg_config = {
    min_size         = 1
    max_size         = 2
    desired_capacity = 1
  }
}

run "launch_template_provisioned" {
  command = apply

  assert {
    condition     = can(regex("^lt-", output.launch_template_id))
    error_message = "launch_template_id output should be a valid launch template id"
  }

  assert {
    condition     = output.launch_template_latest_version >= 1
    error_message = "launch_template_latest_version should be >= 1 after apply"
  }
}

run "asg_provisioned" {
  command = apply

  assert {
    condition     = length(output.asg_name) > 0
    error_message = "asg_name output should be populated"
  }

  assert {
    condition     = can(regex("^arn:aws:autoscaling:", output.asg_arn))
    error_message = "asg_arn output should be a valid ASG ARN"
  }
}

run "target_group_wired_to_asg" {
  command = apply

  assert {
    condition     = can(regex("^arn:aws:elasticloadbalancing:.+:targetgroup/", output.target_group_arn))
    error_message = "target_group_arn output should be a valid TG ARN when target_group.enabled"
  }

  assert {
    condition     = contains(aws_autoscaling_group.this.target_group_arns, aws_lb_target_group.this[0].arn)
    error_message = "ASG should be wired to the module-managed target group"
  }
}
