mock_provider "aws" {}

variables {
  name    = "planpal-production-alb"
  alb_arn = "arn:aws:elasticloadbalancing:ap-southeast-3:111122223333:loadbalancer/app/planpal-prd-alb/abcd1234"
}

run "invariants" {
  command = plan

  assert {
    condition     = aws_wafv2_web_acl.this.scope == "REGIONAL"
    error_message = "WAFv2 scope must be REGIONAL (for ALB association)"
  }

  assert {
    condition     = length(aws_wafv2_web_acl.this.default_action) == 1 && length(aws_wafv2_web_acl.this.default_action[0].allow) == 1
    error_message = "Default action must be allow"
  }

  assert {
    condition     = length(aws_wafv2_web_acl.this.rule) == 5
    error_message = "Expected exactly 5 rules (4 managed rule groups + 1 rate limit)"
  }

  assert {
    condition     = aws_wafv2_web_acl.this.visibility_config[0].cloudwatch_metrics_enabled == false
    error_message = "cloudwatch_metrics_enabled must be false (LearnerRoleBoundary-Ch1 blocks CloudWatch)"
  }

  assert {
    condition     = aws_wafv2_web_acl.this.visibility_config[0].sampled_requests_enabled == true
    error_message = "sampled_requests_enabled must be true so we can inspect matches via aws wafv2 get-sampled-requests"
  }

  assert {
    condition     = aws_wafv2_web_acl_association.this.resource_arn == var.alb_arn
    error_message = "Association resource_arn must point at the provided ALB"
  }
}

run "rate_limit_defaults_to_2000" {
  command = plan

  assert {
    condition = anytrue([
      for r in aws_wafv2_web_acl.this.rule :
      r.name == "RateLimitPerIP" && r.priority == 100 && length(r.statement[0].rate_based_statement) == 1
      && r.statement[0].rate_based_statement[0].limit == 2000
      && r.statement[0].rate_based_statement[0].aggregate_key_type == "IP"
    ])
    error_message = "RateLimitPerIP rule must exist at priority 100 with limit 2000 aggregated by IP"
  }

  assert {
    condition = anytrue([
      for r in aws_wafv2_web_acl.this.rule :
      r.name == "RateLimitPerIP" && length(r.action) == 1 && length(r.action[0].block) == 1
    ])
    error_message = "Rate limit rule must have action = block (always enforced, independent of managed-rule count mode)"
  }
}

run "custom_rate_limit_is_honored" {
  command = plan

  variables {
    rate_limit_per_5min = 500
  }

  assert {
    condition = anytrue([
      for r in aws_wafv2_web_acl.this.rule :
      r.name == "RateLimitPerIP" && r.statement[0].rate_based_statement[0].limit == 500
    ])
    error_message = "Custom rate_limit_per_5min variable must flow into the rate-based statement"
  }
}

run "carries_component_tag" {
  command = plan

  assert {
    condition     = aws_wafv2_web_acl.this.tags["Component"] == "security"
    error_message = "Component tag must be present (default 'security') to satisfy policy/main.rego"
  }

  assert {
    condition     = aws_wafv2_web_acl.this.tags["Name"] == var.name
    error_message = "Name tag must equal var.name"
  }
}

run "extra_tags_are_merged" {
  command = plan

  variables {
    tags = { Env = "production", Owner = "Platform" }
  }

  assert {
    condition = (
      aws_wafv2_web_acl.this.tags["Env"] == "production"
      && aws_wafv2_web_acl.this.tags["Owner"] == "Platform"
      && aws_wafv2_web_acl.this.tags["Component"] == "security"
    )
    error_message = "var.tags must be merged with the module-provided Name+Component keys"
  }
}
