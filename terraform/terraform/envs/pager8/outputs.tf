output "pager8_asg_name" {
  value       = module.pager8_backend.asg_name
  description = "Pager8 backend Auto Scaling Group name."
}

output "pager8_target_group_arn" {
  value       = module.pager8_backend.target_group_arn
  description = "Pager8 target group ARN (attached to the shared production ALB)."
}

output "pager8_security_group_id" {
  value       = aws_security_group.pager8.id
  description = "Pager8 instance security group id."
}

output "artifacts_bucket" {
  value       = module.s3_artifacts.bucket_id
  description = "S3 bucket holding Pager8 deploy artifacts."
}

output "secret_name" {
  value       = "${local.name_prefix}-secret-backend"
  description = "Secrets Manager secret name the Pager8 app + Ansible read."
}
