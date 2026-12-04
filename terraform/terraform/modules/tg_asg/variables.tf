variable "name_prefix" {
  type        = string
  description = "Naming prefix for all resources (e.g. `planpal-prd-backend`). Lowercase + hyphens only."

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,30}[a-z0-9]$", var.name_prefix))
    error_message = "name_prefix must be 3-32 chars, lowercase letters/digits/hyphens, starting with a letter and not ending in a hyphen."
  }
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags applied to every resource (merged with module-set Name + Component tags)."
}

variable "service_name" {
  type        = string
  description = "Short service identifier used in the Name tag + as a tag value for Ansible dynamic inventory grouping. e.g. `backend`, `web`."

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.service_name))
    error_message = "service_name must be lowercase letters/digits/hyphens."
  }
}

variable "component" {
  type        = string
  description = "Tag value for `Component`. e.g. `api`, `web`, `worker`."
  default     = "compute"
}

variable "ansible_role" {
  type        = string
  description = "Tag value for `AnsibleRole` -- Ansible's dynamic inventory groups by this."
}

variable "network" {
  type = object({
    vpc_id             = string
    private_subnet_ids = list(string)
    security_group_ids = list(string)
  })

  description = <<-EOT
    Where instances run + which security groups apply.

    private_subnet_ids: subnets the ASG launches instances into (>= 2 recommended for HA).
    security_group_ids: SGs attached to instances (typically a per-service SG that allows ingress from the ALB SG).
  EOT

  validation {
    condition     = length(var.network.private_subnet_ids) >= 1
    error_message = "Provide at least 1 subnet (>= 2 recommended for multi-AZ resilience)."
  }

  validation {
    condition     = length(var.network.security_group_ids) >= 1
    error_message = "Provide at least 1 security group."
  }
}

variable "instance_config" {
  type = object({

    ami_id = string

    instance_type         = optional(string, "t3.small")
    instance_profile_name = optional(string)
    key_name              = optional(string)
    user_data             = optional(string)
    detailed_monitoring   = optional(bool, false)

    root_volume_gb         = optional(number, 20)
    root_volume_type       = optional(string, "gp3")
    root_volume_encrypted  = optional(bool, true)
    root_volume_kms_key_id = optional(string)

    metadata_http_tokens = optional(string, "required")
    metadata_hop_limit   = optional(number, 1)
  })

  description = "What each instance in the ASG looks like (AMI, type, disk, IAM profile, IMDS settings)."

  validation {
    condition     = contains(["required", "optional"], var.instance_config.metadata_http_tokens)
    error_message = "metadata_http_tokens must be `required` (IMDSv2 only) or `optional`."
  }

  validation {
    condition     = var.instance_config.root_volume_gb >= 8
    error_message = "root_volume_gb must be at least 8 GB."
  }
}

variable "asg_config" {
  type = object({
    min_size         = optional(number, 1)
    max_size         = optional(number, 3)
    desired_capacity = optional(number, 1)

    health_check_type         = optional(string, "EC2")
    health_check_grace_period = optional(number, 60)
    termination_policies      = optional(list(string), ["OldestInstance"])
    default_cooldown          = optional(number, 300)
    capacity_rebalance        = optional(bool, false)
    protect_from_scale_in     = optional(bool, false)

    instance_refresh_enabled             = optional(bool, true)
    instance_refresh_min_healthy_percent = optional(number, 90)
    instance_refresh_warmup              = optional(number, 60)

    ignore_desired_capacity = optional(bool, true)
  })

  default     = {}
  description = "ASG sizing + replacement strategy. All fields optional."

  validation {
    condition     = contains(["EC2", "ELB"], var.asg_config.health_check_type)
    error_message = "asg_config.health_check_type must be `EC2` or `ELB`."
  }

  validation {
    condition     = var.asg_config.min_size <= var.asg_config.desired_capacity
    error_message = "asg_config.desired_capacity must be >= min_size."
  }

  validation {
    condition     = var.asg_config.desired_capacity <= var.asg_config.max_size
    error_message = "asg_config.desired_capacity must be <= max_size."
  }
}

variable "target_group" {
  type = object({
    enabled = optional(bool, true)

    port                 = optional(number, 8080)
    protocol             = optional(string, "HTTP")
    target_type          = optional(string, "instance")
    deregistration_delay = optional(number, 30)

    health_check_path     = optional(string, "/health")
    health_check_port     = optional(string, "traffic-port")
    health_check_protocol = optional(string, "HTTP")
    health_check_interval = optional(number, 30)
    health_check_timeout  = optional(number, 5)
    healthy_threshold     = optional(number, 2)
    unhealthy_threshold   = optional(number, 5)
    health_check_matcher  = optional(string, "200-299")

    stickiness_enabled  = optional(bool, false)
    stickiness_duration = optional(number, 86400)
  })

  default     = {}
  description = "Target Group settings. Set `enabled = false` for an ASG with no load balancer (rare)."

  validation {
    condition     = contains(["HTTP", "HTTPS"], var.target_group.protocol)
    error_message = "target_group.protocol must be `HTTP` or `HTTPS`."
  }

  validation {
    condition     = contains(["instance", "ip", "lambda", "alb"], var.target_group.target_type)
    error_message = "target_group.target_type must be one of instance, ip, lambda, alb."
  }
}

variable "listener_rule" {
  type = object({
    enabled       = optional(bool, false)
    listener_arn  = optional(string)
    priority      = optional(number, 100)
    path_patterns = optional(list(string))
    host_headers  = optional(list(string))
  })

  default     = {}
  description = <<-EOT
    Optional ALB listener rule that routes matching requests to this TG.

    Set `enabled = true` and pass `listener_arn` (from your alb module's output)
    plus at least one of `path_patterns` or `host_headers`.

    Leave disabled if you want to wire the TG up externally (e.g. multi-rule
    setups built outside this module).
  EOT

  validation {
    condition     = !var.listener_rule.enabled || var.listener_rule.listener_arn != null
    error_message = "listener_rule.listener_arn is required when listener_rule.enabled = true."
  }

  validation {
    condition = (
      !var.listener_rule.enabled ||
      (try(length(var.listener_rule.path_patterns), 0) > 0 ||
      try(length(var.listener_rule.host_headers), 0) > 0)
    )
    error_message = "When listener_rule.enabled = true, provide at least one path_pattern or host_header."
  }

  validation {
    condition     = var.listener_rule.priority >= 1 && var.listener_rule.priority <= 50000
    error_message = "listener_rule.priority must be between 1 and 50000."
  }
}

variable "scaling_policy" {
  type = object({
    enabled          = optional(bool, false)
    metric           = optional(string, "cpu")
    target_value     = optional(number, 60)
    disable_scale_in = optional(bool, false)

    alb_arn_suffix = optional(string)
  })

  default     = {}
  description = "Optional target-tracking autoscaling policy. Set enabled = true to use."

  validation {
    condition = contains(
      ["cpu", "alb_request_count", "network_in", "network_out"],
      var.scaling_policy.metric
    )
    error_message = "scaling_policy.metric must be one of cpu, alb_request_count, network_in, network_out."
  }

  validation {
    condition     = !var.scaling_policy.enabled || var.scaling_policy.metric != "alb_request_count" || var.scaling_policy.alb_arn_suffix != null
    error_message = "scaling_policy.alb_arn_suffix is required when metric = `alb_request_count`."
  }
}
