output "asg_id" {
  value       = aws_autoscaling_group.this.id
  description = "AutoScaling Group id."
}

output "asg_name" {
  value       = aws_autoscaling_group.this.name
  description = "AutoScaling Group name (auto-generated, use this for CloudWatch alarm references)."
}

output "asg_arn" {
  value       = aws_autoscaling_group.this.arn
  description = "AutoScaling Group ARN."
}

output "launch_template_id" {
  value       = aws_launch_template.this.id
  description = "Launch template id."
}

output "launch_template_latest_version" {
  value       = aws_launch_template.this.latest_version
  description = "Latest version number of the launch template."
}

output "target_group_arn" {
  value       = var.target_group.enabled ? aws_lb_target_group.this[0].arn : null
  description = "Target group ARN. Feed this into your alb module (e.g. api_target_group_arn). null if target_group.enabled = false."
}

output "target_group_arn_suffix" {
  value       = var.target_group.enabled ? aws_lb_target_group.this[0].arn_suffix : null
  description = "Target group ARN suffix (the trailing 'targetgroup/<name>/<id>' part). Needed for ALBRequestCountPerTarget metrics."
}

output "target_group_name" {
  value       = var.target_group.enabled ? aws_lb_target_group.this[0].name : null
  description = "Target group name."
}

output "listener_rule_arn" {
  value       = var.listener_rule.enabled && var.target_group.enabled ? aws_lb_listener_rule.this[0].arn : null
  description = "ALB listener rule ARN. null when listener_rule.enabled = false."
}

output "scaling_policy_arn" {
  value       = var.scaling_policy.enabled ? aws_autoscaling_policy.this[0].arn : null
  description = "Target-tracking scaling policy ARN. null when scaling_policy.enabled = false."
}
