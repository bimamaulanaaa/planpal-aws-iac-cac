
mock_provider "aws" {}

variables {
  name_prefix  = "test-prd"
  service_name = "svc"
  component    = "api"
  ansible_role = "svc"

  network = {
    vpc_id             = "vpc-0123456789abcdef0"
    private_subnet_ids = ["subnet-aaa1111111111111", "subnet-bbb2222222222222"]
    security_group_ids = ["sg-ccc3333333333333"]
  }

  instance_config = {
    ami_id = "ami-0123456789abcdef0"
  }
}

run "defaults_create_expected_resources" {
  command = plan

  assert {
    condition     = length(aws_lb_target_group.this) == 1
    error_message = "TG should be created by default (target_group.enabled defaults to true)"
  }

  assert {
    condition     = length(aws_lb_listener_rule.this) == 0
    error_message = "listener_rule should be off by default"
  }

  assert {
    condition     = length(aws_autoscaling_policy.this) == 0
    error_message = "scaling_policy should be off by default"
  }
}

run "default_asg_sizing_and_health" {
  command = plan

  assert {
    condition     = aws_autoscaling_group.this.min_size == 1
    error_message = "Default min_size should be 1"
  }

  assert {
    condition     = aws_autoscaling_group.this.max_size == 3
    error_message = "Default max_size should be 3"
  }

  assert {
    condition     = aws_autoscaling_group.this.desired_capacity == 1
    error_message = "Default desired_capacity should be 1"
  }

  assert {
    condition     = aws_autoscaling_group.this.health_check_type == "EC2"
    error_message = "Default health_check_type should be EC2"
  }
}

run "default_imdsv2_required" {
  command = plan

  assert {
    condition     = aws_launch_template.this.metadata_options[0].http_tokens == "required"
    error_message = "Default IMDS should require v2 tokens (no IMDSv1)"
  }

  assert {
    condition     = aws_launch_template.this.metadata_options[0].http_put_response_hop_limit == 1
    error_message = "Default IMDS hop limit should be 1"
  }
}

run "default_root_volume_is_encrypted_gp3" {
  command = plan

  assert {
    condition     = aws_launch_template.this.block_device_mappings[0].ebs[0].volume_size == 20
    error_message = "Default root volume should be 20 GB"
  }

  assert {
    condition     = aws_launch_template.this.block_device_mappings[0].ebs[0].volume_type == "gp3"
    error_message = "Default root volume type should be gp3"
  }

  assert {
    condition     = aws_launch_template.this.block_device_mappings[0].ebs[0].encrypted == "true"
    error_message = "Root volume should be encrypted by default"
  }

  assert {
    condition     = aws_launch_template.this.block_device_mappings[0].ebs[0].delete_on_termination == "true"
    error_message = "Root volume should be deleted with the instance"
  }
}

run "lt_uses_provided_ami_and_type" {
  command = plan

  variables {
    instance_config = {
      ami_id        = "ami-deadbeef"
      instance_type = "t3.medium"
    }
  }

  assert {
    condition     = aws_launch_template.this.image_id == "ami-deadbeef"
    error_message = "LT should use ami_id from instance_config"
  }

  assert {
    condition     = aws_launch_template.this.instance_type == "t3.medium"
    error_message = "LT should use instance_type from instance_config"
  }
}

run "lt_base64_encodes_user_data" {
  command = plan

  variables {
    instance_config = {
      ami_id    = "ami-0123456789abcdef0"
      user_data = "#!/bin/bash\necho hello"
    }
  }

  assert {
    condition     = aws_launch_template.this.user_data == base64encode("#!/bin/bash\necho hello")
    error_message = "user_data should be base64-encoded inside the LT"
  }
}

run "lt_omits_iam_block_when_no_profile" {
  command = plan

  assert {
    condition     = length(aws_launch_template.this.iam_instance_profile) == 0
    error_message = "iam_instance_profile block should be omitted when instance_profile_name is null"
  }
}

run "lt_includes_iam_block_when_profile_set" {
  command = plan

  variables {
    instance_config = {
      ami_id                = "ami-0123456789abcdef0"
      instance_profile_name = "test-instance-profile"
    }
  }

  assert {
    condition     = length(aws_launch_template.this.iam_instance_profile) == 1
    error_message = "iam_instance_profile block should appear when name is provided"
  }

  assert {
    condition     = aws_launch_template.this.iam_instance_profile[0].name == "test-instance-profile"
    error_message = "iam_instance_profile name should match input"
  }
}

run "lt_attaches_all_security_groups" {
  command = plan

  variables {
    network = {
      vpc_id             = "vpc-0123456789abcdef0"
      private_subnet_ids = ["subnet-aaa1111111111111", "subnet-bbb2222222222222"]
      security_group_ids = ["sg-aaa", "sg-bbb"]
    }
  }

  assert {
    condition     = length(aws_launch_template.this.vpc_security_group_ids) == 2
    error_message = "LT should attach all SGs from network.security_group_ids"
  }

  assert {
    condition     = contains(aws_launch_template.this.vpc_security_group_ids, "sg-aaa")
    error_message = "LT should attach sg-aaa"
  }
}

run "tg_defaults" {
  command = plan

  assert {
    condition     = aws_lb_target_group.this[0].port == 8080
    error_message = "Default TG port should be 8080"
  }

  assert {
    condition     = aws_lb_target_group.this[0].protocol == "HTTP"
    error_message = "Default TG protocol should be HTTP"
  }

  assert {
    condition     = aws_lb_target_group.this[0].target_type == "instance"
    error_message = "Default TG target_type should be instance"
  }

  assert {
    condition     = aws_lb_target_group.this[0].health_check[0].path == "/health"
    error_message = "Default TG health check path should be /health"
  }

  assert {
    condition     = aws_lb_target_group.this[0].health_check[0].matcher == "200-299"
    error_message = "Default TG matcher should be 200-299"
  }

  assert {
    condition     = aws_lb_target_group.this[0].health_check[0].unhealthy_threshold == 5
    error_message = "Default TG unhealthy_threshold should be 5 so an in-place app restart survives without ASG replacement"
  }

  assert {
    condition     = tonumber(aws_lb_target_group.this[0].deregistration_delay) == 30
    error_message = "Default deregistration_delay should be 30"
  }
}

run "tg_disabled_removes_resource_and_clears_asg_arns" {
  command = plan

  variables {
    target_group = { enabled = false }
  }

  assert {
    condition     = length(aws_lb_target_group.this) == 0
    error_message = "TG should not be created when target_group.enabled = false"
  }

  assert {
    condition     = length(aws_autoscaling_group.this.target_group_arns) == 0
    error_message = "ASG.target_group_arns should be empty when TG is disabled"
  }
}

run "tg_custom_config_passthrough" {
  command = plan

  variables {
    target_group = {
      port                 = 3000
      health_check_path    = "/api/health"
      healthy_threshold    = 3
      health_check_matcher = "200,201,204"
    }
  }

  assert {
    condition     = aws_lb_target_group.this[0].port == 3000
    error_message = "Custom port should propagate to TG"
  }

  assert {
    condition     = aws_lb_target_group.this[0].health_check[0].path == "/api/health"
    error_message = "Custom health_check_path should propagate"
  }

  assert {
    condition     = aws_lb_target_group.this[0].health_check[0].healthy_threshold == 3
    error_message = "Custom healthy_threshold should propagate"
  }

  assert {
    condition     = aws_lb_target_group.this[0].health_check[0].matcher == "200,201,204"
    error_message = "Custom matcher should propagate"
  }
}

run "tg_stickiness_enabled_when_set" {
  command = plan

  variables {
    target_group = {
      stickiness_enabled  = true
      stickiness_duration = 3600
    }
  }

  assert {
    condition     = aws_lb_target_group.this[0].stickiness[0].enabled == true
    error_message = "stickiness.enabled should be true when stickiness_enabled is set"
  }

  assert {
    condition     = aws_lb_target_group.this[0].stickiness[0].cookie_duration == 3600
    error_message = "stickiness.cookie_duration should match input"
  }
}

run "asg_sizing_from_config" {
  command = plan

  variables {
    asg_config = {
      min_size         = 2
      max_size         = 10
      desired_capacity = 4
    }
  }

  assert {
    condition     = aws_autoscaling_group.this.min_size == 2
    error_message = "min_size should propagate"
  }

  assert {
    condition     = aws_autoscaling_group.this.max_size == 10
    error_message = "max_size should propagate"
  }

  assert {
    condition     = aws_autoscaling_group.this.desired_capacity == 4
    error_message = "desired_capacity should propagate"
  }
}

run "asg_attaches_tg_arn_when_enabled" {
  command = plan

  assert {
    condition     = length(aws_autoscaling_group.this.target_group_arns) == 1
    error_message = "ASG should attach the TG when target_group.enabled = true (default)"
  }
}

run "asg_uses_all_provided_subnets" {
  command = plan

  variables {
    network = {
      vpc_id             = "vpc-0123456789abcdef0"
      private_subnet_ids = ["subnet-aaa1111111111111", "subnet-bbb2222222222222", "subnet-ccc3333333333333"]
      security_group_ids = ["sg-ccc3333333333333"]
    }
  }

  assert {
    condition     = length(aws_autoscaling_group.this.vpc_zone_identifier) == 3
    error_message = "ASG should fan out across all subnets in network.private_subnet_ids"
  }
}

run "asg_instance_refresh_on_by_default" {
  command = plan

  assert {
    condition     = length(aws_autoscaling_group.this.instance_refresh) == 1
    error_message = "instance_refresh block should be present by default"
  }

  assert {
    condition     = aws_autoscaling_group.this.instance_refresh[0].strategy == "Rolling"
    error_message = "instance_refresh strategy should be Rolling"
  }

  assert {
    condition     = contains(aws_autoscaling_group.this.instance_refresh[0].triggers, "launch_template")
    error_message = "instance_refresh should trigger on launch_template changes"
  }

  assert {
    condition     = aws_autoscaling_group.this.instance_refresh[0].preferences[0].min_healthy_percentage == 90
    error_message = "Default min_healthy_percentage should be 90"
  }
}

run "asg_instance_refresh_disabled" {
  command = plan

  variables {
    asg_config = { instance_refresh_enabled = false }
  }

  assert {
    condition     = length(aws_autoscaling_group.this.instance_refresh) == 0
    error_message = "instance_refresh block should be omitted when disabled"
  }
}

run "asg_health_check_elb_when_set" {
  command = plan

  variables {
    asg_config = { health_check_type = "ELB" }
  }

  assert {
    condition     = aws_autoscaling_group.this.health_check_type == "ELB"
    error_message = "ASG.health_check_type should be ELB when set"
  }
}

run "listener_rule_off_by_default" {
  command = plan

  assert {
    condition     = length(aws_lb_listener_rule.this) == 0
    error_message = "listener_rule should not be created when disabled"
  }
}

run "listener_rule_created_with_path_patterns" {
  command = plan

  variables {
    listener_rule = {
      enabled       = true
      listener_arn  = "arn:aws:elasticloadbalancing:ap-southeast-3:111122223333:listener/app/test-alb/abc/def"
      priority      = 50
      path_patterns = ["/api/*", "/v2/*"]
    }
  }

  assert {
    condition     = length(aws_lb_listener_rule.this) == 1
    error_message = "listener_rule should be created when enabled"
  }

  assert {
    condition     = aws_lb_listener_rule.this[0].priority == 50
    error_message = "listener_rule priority should propagate"
  }

  assert {
    condition = anytrue([
      for c in aws_lb_listener_rule.this[0].condition :
      length(c.path_pattern) > 0 && contains(c.path_pattern[0].values, "/api/*")
    ])
    error_message = "listener_rule should match the /api/* path pattern"
  }

  assert {
    condition = anytrue([
      for c in aws_lb_listener_rule.this[0].condition :
      length(c.path_pattern) > 0 && contains(c.path_pattern[0].values, "/v2/*")
    ])
    error_message = "listener_rule should match the /v2/* path pattern"
  }
}

run "listener_rule_supports_host_headers" {
  command = plan

  variables {
    listener_rule = {
      enabled      = true
      listener_arn = "arn:aws:elasticloadbalancing:ap-southeast-3:111122223333:listener/app/test-alb/abc/def"
      host_headers = ["api.example.com"]
    }
  }

  assert {
    condition = anytrue([
      for c in aws_lb_listener_rule.this[0].condition :
      length(c.host_header) > 0 && contains(c.host_header[0].values, "api.example.com")
    ])
    error_message = "listener_rule should include the host_header condition"
  }
}

run "scaling_policy_off_by_default" {
  command = plan

  assert {
    condition     = length(aws_autoscaling_policy.this) == 0
    error_message = "scaling_policy should be off by default"
  }
}

run "scaling_policy_cpu_target_tracking" {
  command = plan

  variables {
    scaling_policy = {
      enabled      = true
      metric       = "cpu"
      target_value = 60
    }
  }

  assert {
    condition     = length(aws_autoscaling_policy.this) == 1
    error_message = "scaling_policy should be created when enabled"
  }

  assert {
    condition     = aws_autoscaling_policy.this[0].policy_type == "TargetTrackingScaling"
    error_message = "scaling_policy should be TargetTrackingScaling"
  }

  assert {
    condition     = aws_autoscaling_policy.this[0].target_tracking_configuration[0].predefined_metric_specification[0].predefined_metric_type == "ASGAverageCPUUtilization"
    error_message = "metric=cpu should map to ASGAverageCPUUtilization"
  }

  assert {
    condition     = aws_autoscaling_policy.this[0].target_tracking_configuration[0].target_value == 60
    error_message = "target_value should propagate"
  }
}

run "scaling_policy_alb_request_count_emits_resource_label" {
  command = plan

  variables {
    scaling_policy = {
      enabled        = true
      metric         = "alb_request_count"
      target_value   = 1000
      alb_arn_suffix = "app/test-alb/abcdef0123456789"
    }
  }

  assert {
    condition     = aws_autoscaling_policy.this[0].target_tracking_configuration[0].predefined_metric_specification[0].predefined_metric_type == "ALBRequestCountPerTarget"
    error_message = "metric=alb_request_count should map to ALBRequestCountPerTarget"
  }

  assert {
    condition     = startswith(aws_autoscaling_policy.this[0].target_tracking_configuration[0].predefined_metric_specification[0].resource_label, "app/test-alb/abcdef0123456789/")
    error_message = "resource_label should begin with the ALB ARN suffix"
  }
}

run "user_tags_override_module_defaults" {
  command = plan

  variables {
    tags = {
      Project   = "planpal"
      Env       = "prd"
      Owner     = "Platform"
      ManagedBy = "terraform"
      Component = "backend-custom"
    }
  }

  assert {
    condition     = aws_launch_template.this.tags["Project"] == "planpal"
    error_message = "var.tags should be merged onto LT tags"
  }

  assert {
    condition     = aws_launch_template.this.tags["Env"] == "prd"
    error_message = "var.tags should be merged onto LT tags"
  }

  assert {
    condition     = aws_launch_template.this.tags["Owner"] == "Platform"
    error_message = "var.tags should be merged onto LT tags"
  }

  assert {
    condition     = aws_launch_template.this.tags["ManagedBy"] == "terraform"
    error_message = "var.tags should be merged onto LT tags"
  }

  assert {
    condition     = aws_launch_template.this.tags["Component"] == "backend-custom"
    error_message = "var.tags should override the module's default Component value"
  }

  assert {
    condition     = aws_launch_template.this.tags["Name"] == "test-prd-lt-svc"
    error_message = "LT Name tag should be {name_prefix}-lt-{service_name}"
  }

  assert {
    condition = contains([
      for tag in aws_autoscaling_group.this.tag :
      "${tag.key}:${tag.value}:${tag.propagate_at_launch}"
    ], "Project:planpal:true")
    error_message = "Project should be propagated to ASG instances"
  }

  assert {
    condition = contains([
      for tag in aws_autoscaling_group.this.tag :
      "${tag.key}:${tag.value}:${tag.propagate_at_launch}"
    ], "Env:prd:true")
    error_message = "Env should be propagated to ASG instances"
  }

  assert {
    condition = contains([
      for tag in aws_autoscaling_group.this.tag :
      "${tag.key}:${tag.value}:${tag.propagate_at_launch}"
    ], "Owner:Platform:true")
    error_message = "Owner should be propagated to ASG instances"
  }

  assert {
    condition = contains([
      for tag in aws_autoscaling_group.this.tag :
      "${tag.key}:${tag.value}:${tag.propagate_at_launch}"
    ], "ManagedBy:terraform:true")
    error_message = "ManagedBy should be propagated to ASG instances"
  }
}

run "tg_has_distinct_name_and_component_tag" {
  command = plan

  assert {
    condition     = aws_lb_target_group.this[0].tags["Name"] == "test-prd-tg-svc"
    error_message = "TG Name tag should be {name_prefix}-tg-{service_name}"
  }

  assert {
    condition     = aws_lb_target_group.this[0].tags["Component"] == "lb-target"
    error_message = "TG Component tag should be lb-target (not compute)"
  }
}

run "reject_uppercase_name_prefix" {
  command = plan
  variables { name_prefix = "TEST-PRD-SVC" }
  expect_failures = [var.name_prefix]
}

run "reject_name_prefix_starting_with_digit" {
  command = plan
  variables { name_prefix = "1test-prd" }
  expect_failures = [var.name_prefix]
}

run "reject_name_prefix_ending_with_hyphen" {
  command = plan
  variables { name_prefix = "test-prd-" }
  expect_failures = [var.name_prefix]
}

run "reject_empty_subnets" {
  command = plan

  variables {
    network = {
      vpc_id             = "vpc-0123456789abcdef0"
      private_subnet_ids = []
      security_group_ids = ["sg-ccc3333333333333"]
    }
  }

  expect_failures = [var.network]
}

run "reject_empty_security_groups" {
  command = plan

  variables {
    network = {
      vpc_id             = "vpc-0123456789abcdef0"
      private_subnet_ids = ["subnet-aaa1111111111111", "subnet-bbb2222222222222"]
      security_group_ids = []
    }
  }

  expect_failures = [var.network]
}

run "reject_disabled_imds_tokens" {
  command = plan

  variables {
    instance_config = {
      ami_id               = "ami-0123456789abcdef0"
      metadata_http_tokens = "disabled"
    }
  }

  expect_failures = [var.instance_config]
}

run "reject_undersized_root_volume" {
  command = plan

  variables {
    instance_config = {
      ami_id         = "ami-0123456789abcdef0"
      root_volume_gb = 4
    }
  }

  expect_failures = [var.instance_config]
}

run "reject_min_greater_than_desired" {
  command = plan

  variables {
    asg_config = {
      min_size         = 5
      desired_capacity = 2
      max_size         = 10
    }
  }

  expect_failures = [var.asg_config]
}

run "reject_desired_greater_than_max" {
  command = plan

  variables {
    asg_config = {
      min_size         = 1
      desired_capacity = 8
      max_size         = 4
    }
  }

  expect_failures = [var.asg_config]
}

run "reject_bad_health_check_type" {
  command = plan

  variables {
    asg_config = { health_check_type = "Custom" }
  }

  expect_failures = [var.asg_config]
}

run "reject_bad_target_group_protocol" {
  command = plan

  variables {
    target_group = { protocol = "TCP" }
  }

  expect_failures = [var.target_group]
}

run "reject_bad_target_type" {
  command = plan

  variables {
    target_group = { target_type = "container" }
  }

  expect_failures = [var.target_group]
}

run "reject_listener_rule_enabled_without_arn" {
  command = plan

  variables {
    listener_rule = {
      enabled       = true
      path_patterns = ["/api/*"]
    }
  }

  expect_failures = [var.listener_rule]
}

run "reject_listener_rule_enabled_without_path_or_host" {
  command = plan

  variables {
    listener_rule = {
      enabled      = true
      listener_arn = "arn:aws:elasticloadbalancing:ap-southeast-3:111122223333:listener/app/test-alb/abc/def"
    }
  }

  expect_failures = [var.listener_rule]
}

run "reject_listener_rule_priority_zero" {
  command = plan

  variables {
    listener_rule = {
      enabled       = true
      listener_arn  = "arn:aws:elasticloadbalancing:ap-southeast-3:111122223333:listener/app/test-alb/abc/def"
      priority      = 0
      path_patterns = ["/api/*"]
    }
  }

  expect_failures = [var.listener_rule]
}

run "reject_bad_scaling_metric" {
  command = plan

  variables {
    scaling_policy = {
      enabled = true
      metric  = "disk"
    }
  }

  expect_failures = [var.scaling_policy]
}

run "reject_alb_request_count_without_arn_suffix" {
  command = plan

  variables {
    scaling_policy = {
      enabled = true
      metric  = "alb_request_count"
    }
  }

  expect_failures = [var.scaling_policy]
}

run "asg_uses_concrete_latest_launch_template_version" {
  command = apply

  override_resource {
    target = aws_launch_template.this
    values = {
      id             = "lt-0123456789abcdef0"
      latest_version = 2
    }
  }

  assert {
    condition     = aws_autoscaling_group.this.launch_template[0].version == "2"
    error_message = "ASG should reference the concrete latest launch template version"
  }
}
