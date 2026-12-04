
locals {

  default_tags = {
    Component   = var.component
    AnsibleRole = var.ansible_role
    ServiceName = var.service_name
  }
  common_tags = merge(local.default_tags, var.tags)

  asg_name_tag = "${var.name_prefix}-ec2-${var.service_name}"
  tg_name_tag  = "${var.name_prefix}-tg-${var.service_name}"

  instance_tags = merge(local.common_tags, { Name = local.asg_name_tag })
}

resource "aws_launch_template" "this" {
  name_prefix = "${var.name_prefix}-lt-${var.service_name}-"
  description = "Launch template for ${var.name_prefix} -- ${var.service_name}."

  image_id      = var.instance_config.ami_id
  instance_type = var.instance_config.instance_type
  key_name      = var.instance_config.key_name

  user_data = var.instance_config.user_data == null ? null : base64encode(var.instance_config.user_data)

  vpc_security_group_ids = var.network.security_group_ids

  dynamic "iam_instance_profile" {
    for_each = var.instance_config.instance_profile_name == null ? [] : [1]
    content {
      name = var.instance_config.instance_profile_name
    }
  }

  monitoring {
    enabled = var.instance_config.detailed_monitoring
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = var.instance_config.metadata_hop_limit
  }

  block_device_mappings {
    device_name = "/dev/sda1"
    ebs {
      volume_size           = var.instance_config.root_volume_gb
      volume_type           = var.instance_config.root_volume_type
      encrypted             = var.instance_config.root_volume_encrypted
      kms_key_id            = var.instance_config.root_volume_kms_key_id
      delete_on_termination = true
    }
  }

  tag_specifications {
    resource_type = "instance"
    tags          = local.instance_tags
  }

  tag_specifications {
    resource_type = "volume"
    tags = merge(local.instance_tags, {
      Name = "${local.asg_name_tag}-root"
    })
  }

  tags = merge({
    Name      = "${var.name_prefix}-lt-${var.service_name}"
    Component = var.component
  }, local.common_tags)

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_lb_target_group" "this" {
  count = var.target_group.enabled ? 1 : 0

  name        = local.tg_name_tag
  port        = var.target_group.port
  protocol    = var.target_group.protocol
  vpc_id      = var.network.vpc_id
  target_type = var.target_group.target_type

  deregistration_delay = var.target_group.deregistration_delay

  health_check {
    path                = var.target_group.health_check_path
    port                = var.target_group.health_check_port
    protocol            = var.target_group.health_check_protocol
    interval            = var.target_group.health_check_interval
    timeout             = var.target_group.health_check_timeout
    healthy_threshold   = var.target_group.healthy_threshold
    unhealthy_threshold = var.target_group.unhealthy_threshold
    matcher             = var.target_group.health_check_matcher
  }

  dynamic "stickiness" {
    for_each = var.target_group.stickiness_enabled ? [1] : []
    content {
      type            = "lb_cookie"
      cookie_duration = var.target_group.stickiness_duration
      enabled         = true
    }
  }

  tags = merge(local.common_tags, {
    Name      = local.tg_name_tag
    Component = "lb-target"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_autoscaling_group" "this" {
  name_prefix = "${var.name_prefix}-asg-${var.service_name}-"

  vpc_zone_identifier = var.network.private_subnet_ids

  min_size         = var.asg_config.min_size
  max_size         = var.asg_config.max_size
  desired_capacity = var.asg_config.desired_capacity

  health_check_type         = var.asg_config.health_check_type
  health_check_grace_period = var.asg_config.health_check_grace_period
  termination_policies      = var.asg_config.termination_policies
  default_cooldown          = var.asg_config.default_cooldown
  capacity_rebalance        = var.asg_config.capacity_rebalance
  protect_from_scale_in     = var.asg_config.protect_from_scale_in

  launch_template {
    id      = aws_launch_template.this.id
    version = aws_launch_template.this.latest_version
  }

  target_group_arns = var.target_group.enabled ? [aws_lb_target_group.this[0].arn] : []

  dynamic "instance_refresh" {
    for_each = var.asg_config.instance_refresh_enabled ? [1] : []
    content {
      strategy = "Rolling"
      preferences {
        min_healthy_percentage = var.asg_config.instance_refresh_min_healthy_percent
        instance_warmup        = var.asg_config.instance_refresh_warmup
      }
      triggers = ["launch_template"]
    }
  }

  dynamic "tag" {
    for_each = local.instance_tags
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  lifecycle {
    create_before_destroy = true
    ignore_changes        = [desired_capacity]
  }
}

resource "aws_lb_listener_rule" "this" {
  count = var.listener_rule.enabled && var.target_group.enabled ? 1 : 0

  listener_arn = var.listener_rule.listener_arn
  priority     = var.listener_rule.priority

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this[0].arn
  }

  dynamic "condition" {
    for_each = try(length(var.listener_rule.path_patterns), 0) > 0 ? [1] : []
    content {
      path_pattern {
        values = var.listener_rule.path_patterns
      }
    }
  }

  dynamic "condition" {
    for_each = try(length(var.listener_rule.host_headers), 0) > 0 ? [1] : []
    content {
      host_header {
        values = var.listener_rule.host_headers
      }
    }
  }

  tags = merge(local.common_tags, {
    Name      = "${var.name_prefix}-rule-${var.service_name}"
    Component = "lb"
  })
}

locals {
  predefined_metric_map = {
    cpu               = "ASGAverageCPUUtilization"
    network_in        = "ASGAverageNetworkIn"
    network_out       = "ASGAverageNetworkOut"
    alb_request_count = "ALBRequestCountPerTarget"
  }
}

resource "aws_autoscaling_policy" "this" {
  count = var.scaling_policy.enabled ? 1 : 0

  name                   = "${var.name_prefix}-target-tracking"
  autoscaling_group_name = aws_autoscaling_group.this.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    target_value     = var.scaling_policy.target_value
    disable_scale_in = var.scaling_policy.disable_scale_in

    predefined_metric_specification {
      predefined_metric_type = local.predefined_metric_map[var.scaling_policy.metric]

      resource_label = var.scaling_policy.metric == "alb_request_count" ? (
        "${var.scaling_policy.alb_arn_suffix}/${aws_lb_target_group.this[0].arn_suffix}"
      ) : null
    }
  }
}
