locals {
  # Metric names must be alphanumeric + underscore.
  metric_prefix = replace(var.name, "-", "_")
}

# AWS managed rule groups start in COUNT mode (log-only). Observe real traffic
# via `aws wafv2 get-sampled-requests` for 24-48h, then flip enforcement on by
# changing each `override_action { count {} }` below to `override_action { none {} }`
# (which lets the managed rule apply its default action, typically block).
# The rate-limit rule below always blocks regardless.
#
# Note: `override_action` is deliberately NOT a `dynamic` block. checkov's
# CKV_AWS_192 (WAFACLCVE202144228) parses dynamic override_action as NoneType
# and crashes; static blocks avoid the crash.
#
# CKV_AWS_192 also wants every managed rule group in enforcement mode so
# Log4Shell payloads are actually blocked. We intentionally stay in count-mode
# during the first 24-48h to sample real traffic. Remove the inline skip below
# when flipping every `override_action { count {} }` to `override_action { none {} }`.
resource "aws_wafv2_web_acl" "this" {
  # checkov:skip=CKV_AWS_192:Managed rules in COUNT mode for initial observation; remove when flipping to enforcement
  # checkov:skip=CKV2_AWS_31:WAF logging requires CloudWatch/Firehose/S3 destination; LearnerRoleBoundary-Ch1 blocks cloudwatch:* and Firehose isn't provisioned. Observability is via `aws wafv2 get-sampled-requests` (see visibility_config.sampled_requests_enabled = true).
  name        = var.name
  description = "${var.name} regional web ACL"
  scope       = "REGIONAL"

  default_action {
    allow {}
  }

  visibility_config {
    # LearnerRoleBoundary-Ch1 blocks cloudwatch:*. Observability is via
    # `aws wafv2 get-sampled-requests` instead of CloudWatch dashboards.
    cloudwatch_metrics_enabled = false
    metric_name                = local.metric_prefix
    sampled_requests_enabled   = true
  }

  # Rule 10 — OWASP Top-10 basics.
  rule {
    name     = "AWSManagedRulesCommonRuleSet"
    priority = 10

    override_action {
      count {}
    }

    statement {
      managed_rule_group_statement {
        vendor_name = "AWS"
        name        = "AWSManagedRulesCommonRuleSet"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = false
      metric_name                = "${local.metric_prefix}_common"
      sampled_requests_enabled   = true
    }
  }

  # Rule 20 — known bad inputs (Log4j, deserialization, etc.).
  rule {
    name     = "AWSManagedRulesKnownBadInputsRuleSet"
    priority = 20

    override_action {
      count {}
    }

    statement {
      managed_rule_group_statement {
        vendor_name = "AWS"
        name        = "AWSManagedRulesKnownBadInputsRuleSet"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = false
      metric_name                = "${local.metric_prefix}_bad_inputs"
      sampled_requests_enabled   = true
    }
  }

  # Rule 30 — Amazon IP reputation list (known malicious sources).
  rule {
    name     = "AWSManagedRulesAmazonIpReputationList"
    priority = 30

    override_action {
      count {}
    }

    statement {
      managed_rule_group_statement {
        vendor_name = "AWS"
        name        = "AWSManagedRulesAmazonIpReputationList"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = false
      metric_name                = "${local.metric_prefix}_ip_reputation"
      sampled_requests_enabled   = true
    }
  }

  # Rule 40 — SQL injection.
  rule {
    name     = "AWSManagedRulesSQLiRuleSet"
    priority = 40

    override_action {
      count {}
    }

    statement {
      managed_rule_group_statement {
        vendor_name = "AWS"
        name        = "AWSManagedRulesSQLiRuleSet"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = false
      metric_name                = "${local.metric_prefix}_sqli"
      sampled_requests_enabled   = true
    }
  }

  # Rule 100 — per-IP rate limit. Always BLOCKs (independent of the count-mode
  # convention on the managed rules above).
  rule {
    name     = "RateLimitPerIP"
    priority = 100

    action {
      block {}
    }

    statement {
      rate_based_statement {
        limit              = var.rate_limit_per_5min
        aggregate_key_type = "IP"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = false
      metric_name                = "${local.metric_prefix}_rate_limit"
      sampled_requests_enabled   = true
    }
  }

  tags = merge(
    {
      Name      = var.name
      Component = var.component
    },
    var.tags,
  )
}

resource "aws_wafv2_web_acl_association" "this" {
  resource_arn = var.alb_arn
  web_acl_arn  = aws_wafv2_web_acl.this.arn
}
