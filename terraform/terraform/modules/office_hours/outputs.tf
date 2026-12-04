output "scheduler_role_arn" {
  value       = aws_iam_role.scheduler.arn
  description = "IAM role EventBridge Scheduler assumes to stop/start the instances."
}

output "stop_schedule_name" {
  value       = aws_scheduler_schedule.stop.name
  description = "Name of the daily stop schedule."
}

output "start_schedule_name" {
  value       = aws_scheduler_schedule.start.name
  description = "Name of the daily start schedule."
}
