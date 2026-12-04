output "alb_security_group_id" {
  value       = aws_security_group.test.id
  description = "Security group id for the ALB."
}

output "public_subnet_ids" {
  value       = [for s in aws_subnet.test : s.id]
  description = "Two public subnet ids in different AZs for the ALB."
}

output "web_target_group_arn" {
  value       = aws_lb_target_group.web.arn
  description = "Default (web) target group ARN."
}

output "api_target_group_arn" {
  value       = aws_lb_target_group.api.arn
  description = "Secondary (api) target group ARN for listener-rule routing."
}

output "acm_certificate_arn" {
  value       = aws_acm_certificate.test.arn
  description = "Imported self-signed ACM certificate ARN (ISSUED immediately, no DNS validation)."
}
