mock_provider "aws" {}

variables {
  name_prefix              = "planpal"
  region                   = "ap-southeast-3"
  instance_ids             = ["i-0123456789abcdef0"]
  permissions_boundary_arn = "arn:aws:iam::123456789012:policy/LearnerRoleBoundary-Ch1"
}

run "schedules_use_office_hours" {
  command = plan

  assert {
    condition     = aws_scheduler_schedule.start.schedule_expression == "cron(0 8 * * ? *)"
    error_message = "Start schedule must fire at 08:00."
  }

  assert {
    condition     = aws_scheduler_schedule.stop.schedule_expression == "cron(0 18 * * ? *)"
    error_message = "Stop schedule must fire at 18:00."
  }

  assert {
    condition     = aws_scheduler_schedule.stop.schedule_expression_timezone == "Asia/Jakarta"
    error_message = "Schedules must use the Asia/Jakarta timezone."
  }
}

run "role_has_permissions_boundary" {
  command = plan

  assert {
    condition     = aws_iam_role.scheduler.permissions_boundary == var.permissions_boundary_arn
    error_message = "Scheduler role must attach the permissions boundary."
  }
}
