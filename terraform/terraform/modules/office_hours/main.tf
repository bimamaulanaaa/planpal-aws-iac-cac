data "aws_caller_identity" "current" {}

locals {
  instance_arns = [
    for id in var.instance_ids :
    "arn:aws:ec2:${var.region}:${data.aws_caller_identity.current.account_id}:instance/${id}"
  ]
}

resource "aws_iam_role" "scheduler" {
  name = "${var.name_prefix}-role-office-hours"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "scheduler.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  permissions_boundary = var.permissions_boundary_arn

  tags = merge({
    Name      = "${var.name_prefix}-role-office-hours"
    Component = var.component
    Role      = "office-hours-scheduler"
  }, var.tags)
}

resource "aws_iam_policy" "scheduler" {
  name = "${var.name_prefix}-policy-office-hours"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["ec2:StartInstances", "ec2:StopInstances"]
      Resource = local.instance_arns
    }]
  })
}

resource "aws_iam_role_policy_attachment" "scheduler" {
  role       = aws_iam_role.scheduler.name
  policy_arn = aws_iam_policy.scheduler.arn
}

resource "aws_scheduler_schedule" "stop" {
  # checkov:skip=CKV_AWS_297:CMK for EventBridge Scheduler input encryption adds ops overhead (key rotation, IAM grants) with no material benefit here — the input is a public EC2 instance id list, not sensitive.
  name                         = "${var.name_prefix}-office-hours-stop"
  schedule_expression          = var.stop_expression
  schedule_expression_timezone = var.timezone

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = "arn:aws:scheduler:::aws-sdk:ec2:stopInstances"
    role_arn = aws_iam_role.scheduler.arn
    input    = jsonencode({ InstanceIds = var.instance_ids })
  }
}

resource "aws_scheduler_schedule" "start" {
  # checkov:skip=CKV_AWS_297:CMK for EventBridge Scheduler input encryption adds ops overhead (key rotation, IAM grants) with no material benefit here — the input is a public EC2 instance id list, not sensitive.
  name                         = "${var.name_prefix}-office-hours-start"
  schedule_expression          = var.start_expression
  schedule_expression_timezone = var.timezone

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = "arn:aws:scheduler:::aws-sdk:ec2:startInstances"
    role_arn = aws_iam_role.scheduler.arn
    input    = jsonencode({ InstanceIds = var.instance_ids })
  }
}
