output "public_subnet_ids" {
  value       = { for k, v in aws_subnet.public : k => v.id }
  description = "Map of short AZ key (e.g. \"a\") → public subnet id. Use values() to flatten to a list for resources expecting `list(string)`."
}

output "private_subnet_ids" {
  value       = { for k, v in aws_subnet.private : k => v.id }
  description = "Map of short AZ key → private subnet id."
}

output "public_subnets" {
  value       = aws_subnet.public
  description = "Full public subnet objects (id, cidr_block, availability_zone, etc.) keyed by short AZ name."
}

output "private_subnets" {
  value       = aws_subnet.private
  description = "Full private subnet objects keyed by short AZ name."
}

output "public_route_table_id" {
  value       = aws_route_table.public.id
  description = "Public route table id (route → IGW)."
}

output "private_route_table_id" {
  value       = aws_route_table.private.id
  description = "Private route table id (route → NAT)."
}

output "s3_vpc_endpoint_id" {
  value       = var.s3_endpoint_enabled ? aws_vpc_endpoint.s3[0].id : null
  description = "S3 Gateway VPC endpoint id. null when s3_endpoint_enabled = false."
}
