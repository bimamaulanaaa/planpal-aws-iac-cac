resource "aws_lb" "this" {

  name               = "${var.name_prefix}-alb"
  load_balancer_type = "application"
  internal           = var.internal
  security_groups    = [var.alb_security_group_id]
  subnets            = var.public_subnet_ids

  enable_deletion_protection = var.enable_deletion_protection

  idle_timeout               = var.idle_timeout
  enable_http2               = var.enable_http2
  drop_invalid_header_fields = true

  dynamic "access_logs" {
    for_each = var.access_logs_bucket != null ? [1] : []
    content {
      bucket  = var.access_logs_bucket
      prefix  = var.access_logs_prefix
      enabled = var.access_logs_enabled
    }
  }

  tags = merge({
    Name      = "${var.name_prefix}-alb"
    Component = "lb"
  }, var.tags)
}
