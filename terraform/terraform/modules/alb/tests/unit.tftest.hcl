mock_provider "aws" {}

variables {
  name_prefix           = "planpal-prod"
  alb_security_group_id = "sg-0123456789abcdef0"
  public_subnet_ids     = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
  acm_certificate_arn   = "arn:aws:acm:ap-southeast-3:111122223333:certificate/abcd"
  web_target_group_arn  = "arn:aws:elasticloadbalancing:ap-southeast-3:111122223333:targetgroup/planpal-prod-tg-web/def"

  listener_rules = [
    {
      name             = "api"
      priority         = 100
      target_group_arn = "arn:aws:elasticloadbalancing:ap-southeast-3:111122223333:targetgroup/planpal-prod-tg-api/abc"
      path_patterns    = ["/api/*"]
    }
  ]
}

run "alb_invariants" {
  command = plan

  assert {
    condition     = aws_lb.this.enable_deletion_protection == true
    error_message = "ALB deletion protection should default to true"
  }

  assert {
    condition     = aws_lb_listener.https.ssl_policy == "ELBSecurityPolicy-TLS13-1-2-2021-06"
    error_message = "HTTPS listener should use the TLS 1.3 SSL policy"
  }

  assert {
    condition     = aws_lb_listener.http_redirect.default_action[0].type == "redirect"
    error_message = "port 80 listener should redirect"
  }

  assert {
    condition     = aws_lb_listener.http_redirect.default_action[0].redirect[0].status_code == "HTTP_301"
    error_message = "port 80 listener should issue a 301 redirect"
  }

  assert {
    condition     = aws_lb_listener.http_redirect.default_action[0].redirect[0].protocol == "HTTPS"
    error_message = "port 80 redirect target protocol should be HTTPS"
  }
}

run "listeners_route_to_target_groups" {
  command = plan

  assert {
    condition     = aws_lb_listener.https.default_action[0].target_group_arn == var.web_target_group_arn
    error_message = "HTTPS listener should forward to the web target group by default"
  }

  assert {
    condition     = aws_lb_listener_rule.this[0].action[0].target_group_arn == var.listener_rules[0].target_group_arn
    error_message = "the /api rule should forward to the api target group"
  }

  assert {
    condition     = aws_lb_listener_rule.this[0].priority == 100
    error_message = "the /api rule should have priority 100"
  }

  assert {
    condition     = anytrue([for c in aws_lb_listener_rule.this[0].condition : contains(c.path_pattern[0].values, "/api/*") if length(c.path_pattern) > 0])
    error_message = "the /api rule should match the /api/* path pattern"
  }
}

run "tags_merge" {
  command = plan

  variables {
    tags = { RefactorTag = "ok" }
  }

  assert {
    condition     = aws_lb.this.tags["RefactorTag"] == "ok"
    error_message = "var.tags should merge onto the ALB tags"
  }

  assert {
    condition     = aws_lb.this.tags["Name"] == "planpal-prod-alb"
    error_message = "ALB Name tag should derive from name_prefix"
  }

  assert {
    condition     = aws_lb.this.tags["Component"] == "lb"
    error_message = "ALB Component tag should be lb"
  }

  assert {
    condition     = aws_lb_listener.https.tags["RefactorTag"] == "ok"
    error_message = "var.tags should merge onto the HTTPS listener tags"
  }
}

run "access_logs_disabled_by_default" {
  command = plan

  assert {
    condition     = length(aws_lb.this.access_logs) == 0
    error_message = "no access_logs_bucket means no access_logs block should be created"
  }
}

run "access_logs_enabled_when_bucket_set" {
  command = plan

  variables {
    access_logs_bucket  = "planpal-prod-alb-logs"
    access_logs_enabled = true
  }

  assert {
    condition     = aws_lb.this.access_logs[0].enabled == true
    error_message = "access_logs_enabled = true should turn the access_logs block on"
  }

  assert {
    condition     = aws_lb.this.access_logs[0].bucket == "planpal-prod-alb-logs"
    error_message = "access_logs should point at the bucket that was passed in"
  }

  assert {
    condition     = aws_lb.this.access_logs[0].prefix == "alb"
    error_message = "access_logs prefix should default to alb"
  }
}

run "access_logs_off_by_default_even_with_bucket" {
  command = plan

  variables {
    access_logs_bucket = "planpal-prod-alb-logs"
  }

  assert {
    condition     = aws_lb.this.access_logs[0].enabled == false
    error_message = "access_logs_enabled should default to false so a bucket alone does not start logging cost"
  }
}

run "apply_computed_structure" {
  command = apply

  override_resource {
    target = aws_lb.this
    values = {
      arn      = "arn:aws:elasticloadbalancing:ap-southeast-3:111122223333:loadbalancer/app/planpal-prod-alb/0123456789abcdef"
      dns_name = "planpal-prod-alb-123456789.ap-southeast-3.elb.amazonaws.com"
      zone_id  = "Z0123456789ABCDEFGHIJ"
    }
  }

  override_resource {
    target = aws_lb_listener.https
    values = {
      arn = "arn:aws:elasticloadbalancing:ap-southeast-3:111122223333:listener/app/planpal-prod-alb/0123456789abcdef/abcdef0123456789"
    }
  }

  assert {
    condition     = length(aws_lb.this.arn) > 0
    error_message = "ALB arn should be known and non-empty after apply"
  }

  assert {
    condition     = length(aws_lb_listener.https.arn) > 0
    error_message = "HTTPS listener arn should be known and non-empty after apply"
  }

  assert {
    condition     = aws_lb.this.name == "planpal-prod-alb"
    error_message = "ALB name should derive from name_prefix"
  }

  assert {
    condition     = output.alb_dns_name == "planpal-prod-alb-123456789.ap-southeast-3.elb.amazonaws.com"
    error_message = "alb_dns_name output should expose the ALB DNS name for the global-env alias record"
  }

  assert {
    condition     = output.alb_zone_id == "Z0123456789ABCDEFGHIJ"
    error_message = "alb_zone_id output should expose the ALB zone id for the global-env alias record"
  }
}

run "no_listener_rules_by_default" {
  command = plan

  variables {
    listener_rules = []
  }

  assert {
    condition     = length(aws_lb_listener_rule.this) == 0
    error_message = "empty listener_rules should create no listener rules; the web target group serves every path"
  }
}

run "multiple_listener_rules_via_count" {
  command = plan

  variables {
    listener_rules = [
      {
        name             = "api"
        priority         = 100
        target_group_arn = "arn:aws:elasticloadbalancing:ap-southeast-3:111122223333:targetgroup/planpal-prod-tg-api/abc"
        path_patterns    = ["/api/*"]
      },
      {
        name             = "admin"
        priority         = 200
        target_group_arn = "arn:aws:elasticloadbalancing:ap-southeast-3:111122223333:targetgroup/planpal-prod-tg-admin/def"
        path_patterns    = ["/admin/*"]
      },
    ]
  }

  assert {
    condition     = length(aws_lb_listener_rule.this) == 2
    error_message = "two listener_rules entries should create two listener rules via count"
  }

  assert {
    condition     = aws_lb_listener_rule.this[1].tags["Name"] == "planpal-prod-rule-admin"
    error_message = "each rule's Name tag should derive from name_prefix and the per-rule name"
  }
}

run "reject_blank_name_prefix" {
  command = plan

  variables {
    name_prefix = "   "
  }

  expect_failures = [var.name_prefix]
}

run "reject_single_public_subnet" {
  command = plan

  variables {
    public_subnet_ids = ["subnet-0123456789abcdef0"]
  }

  expect_failures = [var.public_subnet_ids]
}

run "http2_can_be_disabled" {
  command = plan

  variables {
    enable_http2 = false
  }

  assert {
    condition     = aws_lb.this.enable_http2 == false
    error_message = "enable_http2 = false should turn HTTP/2 off on the ALB"
  }
}

run "custom_idle_timeout" {
  command = plan

  variables {
    idle_timeout = 120
  }

  assert {
    condition     = aws_lb.this.idle_timeout == 120
    error_message = "idle_timeout should flow through to the ALB"
  }
}

run "drop_invalid_headers_enforced" {
  command = plan

  assert {
    condition     = aws_lb.this.drop_invalid_header_fields == true
    error_message = "the ALB must always drop invalid HTTP header fields"
  }
}

run "access_logs_prefix_override" {
  command = plan

  variables {
    access_logs_bucket  = "planpal-prod-alb-logs"
    access_logs_enabled = true
    access_logs_prefix  = "staging-alb"
  }

  assert {
    condition     = aws_lb.this.access_logs[0].prefix == "staging-alb"
    error_message = "access_logs_prefix should override the default prefix"
  }
}

run "listener_rules_carry_component_tag" {
  command = plan

  assert {
    condition     = aws_lb_listener_rule.this[0].tags["Component"] == "lb"
    error_message = "each listener rule should carry the Component = lb tag"
  }
}

run "http_redirect_listens_on_port_80" {
  command = plan

  assert {
    condition     = aws_lb_listener.http_redirect.port == 80
    error_message = "the redirect listener should listen on port 80"
  }

  assert {
    condition     = aws_lb_listener.http_redirect.protocol == "HTTP"
    error_message = "the redirect listener should speak plain HTTP before redirecting"
  }
}
