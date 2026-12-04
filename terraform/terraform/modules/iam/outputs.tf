output "role_names" {
  description = "Map of role name (e.g. web → stg-role-ec2-web)"
  value       = { for k, v in aws_iam_role.this : k => v.name }
}

output "role_arns" {
  description = "Map of role ARN"
  value       = { for k, v in aws_iam_role.this : k => v.arn }
}

output "instance_profile_names" {
  description = "Map of instance profile name (untuk attach ke EC2)"
  value       = { for k, v in aws_iam_instance_profile.this : k => v.name }
}

output "instance_profile_arns" {
  description = "Map of instance profile ARN"
  value       = { for k, v in aws_iam_instance_profile.this : k => v.arn }
}

output "policy_arn" {
  description = "ARN of the app access policy"
  value       = aws_iam_policy.app_access.arn
}
