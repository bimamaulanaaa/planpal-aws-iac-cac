output "vpc_id" {
  value       = module.network.vpc_id
  description = "Shared VPC id (consumed by staging/production via terraform_remote_state)."
}

output "vpc_cidr_block" {
  value       = module.network.vpc_cidr_block
  description = "Shared VPC CIDR block."
}

output "internet_gateway_id" {
  value       = module.network.internet_gateway_id
  description = "Shared Internet Gateway id."
}

output "nat_gateway_id" {
  value       = module.network.nat_gateway_id
  description = "Shared NAT Gateway id (per-env private route tables point here)."
}

output "egress_subnet_id" {
  value       = module.network.egress_subnet_id
  description = "Egress subnet id (hosts the NAT Gateway)."
}

output "public_zone_id" {
  value       = aws_route53_zone.public.zone_id
  description = "Route 53 public hosted zone id."
}

output "public_zone_name_servers" {
  value       = aws_route53_zone.public.name_servers
  description = "Name servers to delegate to the parent zone (give these to the program admin)."
}

output "private_zone_id" {
  value       = aws_route53_zone.private.zone_id
  description = "Route 53 private hosted zone id."
}

output "acm_certificate_arn" {
  value       = aws_acm_certificate_validation.public.certificate_arn
  description = "Validated ACM certificate ARN for *.<public_domain>."
}

output "ssm_bucket" {
  value = module.ssm_bucket.bucket_id
}

output "vpn_client_cidr" {
  value       = var.vpn_client_cidr
  description = "CIDR range OpenVPN hands out to clients. Consumed by per-env stacks to whitelist VPN traffic on internal ALBs / SGs."
}

output "observability_private_ip" {
  value       = module.ec2_observability.private_ips[0]
  description = "Private IP of the observability host."
}

output "observability_fqdn" {
  value       = "observability.${var.private_domain}"
  description = "Private DNS name for the observability host (Grafana UI over VPN, mTLS metrics/logs push target, and OTLP target)."
}
