provider "aws" {
  region = "ap-southeast-3"
}

variables {
  name_prefix                = "g8-pp-test-${formatdate("YYYYMMDDhhmmss", timestamp())}"
  enable_deletion_protection = false

  tags = {
    Environment = "test"
    Project     = "planpal"
  }
}

run "setup" {
  module {
    source = "./tests/setup"
  }

  variables {
    name = "g8a-${formatdate("MMDDhhmmss", timestamp())}"
  }
}

run "alb_provisioned" {
  command = apply

  variables {
    alb_security_group_id = run.setup.alb_security_group_id
    public_subnet_ids     = run.setup.public_subnet_ids
    acm_certificate_arn   = run.setup.acm_certificate_arn
    web_target_group_arn  = run.setup.web_target_group_arn

    listener_rules = [
      {
        name             = "api"
        priority         = 100
        target_group_arn = run.setup.api_target_group_arn
        path_patterns    = ["/api/*"]
      },
    ]
  }

  assert {
    condition     = can(regex("^arn:aws:elasticloadbalancing:", output.alb_arn))
    error_message = "alb_arn output should be a valid ALB ARN"
  }

  assert {
    condition     = length(output.alb_dns_name) > 0 && strcontains(output.alb_dns_name, "elb.amazonaws.com")
    error_message = "alb_dns_name output should be the AWS-assigned ALB DNS name"
  }

  assert {
    condition     = length(output.alb_zone_id) > 0
    error_message = "alb_zone_id output should be populated for Route53 alias records"
  }

  assert {
    condition     = can(regex("^arn:aws:elasticloadbalancing:.+:listener/", output.https_listener_arn))
    error_message = "https_listener_arn output should be a valid listener ARN"
  }

  assert {
    condition     = aws_lb_listener.https.default_action[0].target_group_arn == run.setup.web_target_group_arn
    error_message = "applied HTTPS listener should forward to the web target group"
  }

  assert {
    condition     = aws_lb_listener_rule.this[0].action[0].target_group_arn == run.setup.api_target_group_arn
    error_message = "applied /api rule should forward to the api target group"
  }
}

run "multiple_listener_rules_route" {
  command = apply

  variables {
    alb_security_group_id = run.setup.alb_security_group_id
    public_subnet_ids     = run.setup.public_subnet_ids
    acm_certificate_arn   = run.setup.acm_certificate_arn
    web_target_group_arn  = run.setup.web_target_group_arn

    listener_rules = [
      {
        name             = "api"
        priority         = 100
        target_group_arn = run.setup.api_target_group_arn
        path_patterns    = ["/api/*"]
      },
      {
        name             = "admin"
        priority         = 200
        target_group_arn = run.setup.web_target_group_arn
        path_patterns    = ["/admin/*"]
      },
    ]
  }

  assert {
    condition     = length(aws_lb_listener_rule.this) == 2
    error_message = "two listener_rules entries should provision two listener rules"
  }

  assert {
    condition     = aws_lb_listener_rule.this[1].action[0].target_group_arn == run.setup.web_target_group_arn
    error_message = "the second rule should forward to its target group"
  }
}
