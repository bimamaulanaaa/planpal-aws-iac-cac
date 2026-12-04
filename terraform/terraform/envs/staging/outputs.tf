output "alb_dns_name" {
  value       = module.alb.alb_dns_name
  description = "Public DNS name of the staging ALB."
}

output "public_fqdn" {
  value       = var.public_fqdn
  description = "Public hostname mapped to the ALB."
}

output "redis_private_fqdn" {
  value       = aws_route53_record.redis.fqdn
  description = "Internal DNS name for the Redis host."
}

output "nats_private_fqdn" {
  value       = aws_route53_record.nats.fqdn
  description = "Internal DNS name for the NATS host."
}

output "rds_endpoint" {
  value       = module.rds.endpoint
  description = "RDS endpoint (host:port)."
  sensitive   = true
}

output "rds_master_secret_arn" {
  value       = module.rds.master_secret_arn
  description = "ARN of the AWS-managed RDS master credentials secret."
}

output "backend_asg_name" {
  value       = module.backend.asg_name
  description = "Backend Auto Scaling Group name."
}

output "web_asg_name" {
  value       = module.web.asg_name
  description = "Web Auto Scaling Group name."
}

output "nats_instance_id" {
  value       = module.nats.instance_ids[0]
  description = "NATS EC2 instance id."
}

output "artifacts_bucket" {
  value       = module.s3_artifacts.bucket_id
  description = "Artifacts S3 bucket name."
}

output "public_subnet_ids" {
  value       = { for k, s in aws_subnet.public : k => s.id }
  description = "Public subnet ids by AZ suffix."
}

output "private_subnet_ids" {
  value       = { for k, s in aws_subnet.private : k => s.id }
  description = "Private subnet ids by AZ suffix."
}
