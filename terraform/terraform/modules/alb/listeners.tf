resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = var.acm_certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = var.web_target_group_arn
  }

  tags = merge({
    Name      = "${var.name_prefix}-listener-https"
    Component = "lb"
  }, var.tags)
}

resource "aws_lb_listener_rule" "this" {
  count = length(var.listener_rules)

  listener_arn = aws_lb_listener.https.arn
  priority     = var.listener_rules[count.index].priority

  action {
    type             = "forward"
    target_group_arn = var.listener_rules[count.index].target_group_arn
  }

  condition {
    path_pattern {
      values = var.listener_rules[count.index].path_patterns
    }
  }

  tags = merge({
    Name      = "${var.name_prefix}-rule-${var.listener_rules[count.index].name}"
    Component = "lb"
  }, var.tags)
}

resource "aws_lb_listener" "http_redirect" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }

  tags = merge({
    Name      = "${var.name_prefix}-listener-http-redirect"
    Component = "lb"
  }, var.tags)
}
