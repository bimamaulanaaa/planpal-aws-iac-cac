output "alb_dns_name" {
  value       = module.alb.alb_dns_name
  description = "AWS-assigned DNS name of the ALB. The public_app A-alias points here."
}

output "public_fqdn" {
  value       = var.public_fqdn
  description = "The FQDN end-users hit."
}

output "rds_endpoint" {
  value       = module.rds.endpoint
  description = "RDS endpoint (host:port)."
  sensitive   = true
}

output "rds_master_secret_arn" {
  value       = module.rds.master_secret_arn
  description = "ARN of the AWS-managed master password secret."
}

output "rds_security_group_id" {
  value       = aws_security_group.rds.id
  description = "RDS security group id. The pager8 env adds an ingress rule to it."
}

output "alb_https_listener_arn" {
  value       = module.alb.https_listener_arn
  description = "443 listener ARN. The pager8 env attaches its /v1/* listener rule here."
}

output "alb_security_group_id" {
  value       = aws_security_group.alb.id
  description = "ALB security group id. The pager8 env allows ingress from it to Pager8 instances."
}

output "backend_asg_name" {
  value       = module.backend.asg_name
  description = "Backend ASG name (for CloudWatch alarm refs + manual ops)."
}

output "web_asg_name" {
  value       = module.web.asg_name
  description = "Web ASG name."
}

output "artifacts_bucket" {
  value       = module.s3_artifacts.bucket_id
  description = "S3 bucket holding deploy artifacts."
}

output "private_subnet_ids" {
  value       = module.subnets.private_subnet_ids
  description = "Private subnet ids (map keyed by AZ short name)."
}

output "public_subnet_ids" {
  value       = module.subnets.public_subnet_ids
  description = "Public subnet ids (map keyed by AZ short name)."
}
