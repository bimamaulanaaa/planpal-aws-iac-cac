output "alb_arn" {
  value       = aws_lb.this.arn
  description = "ALB ARN. Pass to modules/waf for the association."
}

output "alb_dns_name" {
  value       = aws_lb.this.dns_name
  description = "ALB's AWS-managed DNS name. Feed this into the Route 53 alias record created in the global env."
}

output "alb_zone_id" {
  value       = aws_lb.this.zone_id
  description = "ALB hosted-zone id. Feed this into the Route 53 alias record created in the global env."
}

output "https_listener_arn" {
  value       = aws_lb_listener.https.arn
  description = "443 listener ARN. Useful if you want to add more listener rules later."
}
