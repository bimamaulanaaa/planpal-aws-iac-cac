output "vpc_id" {
  value       = aws_vpc.this.id
  description = "VPC id."
}

output "vpc_cidr_block" {
  value       = aws_vpc.this.cidr_block
  description = "VPC CIDR block."
}

output "internet_gateway_id" {
  value       = aws_internet_gateway.this.id
  description = "Internet Gateway id."
}

output "nat_gateway_id" {
  value       = aws_nat_gateway.this.id
  description = "NAT Gateway id (consumed by per-env private route tables)."
}

output "nat_eip_id" {
  value       = aws_eip.nat.id
  description = "Elastic IP id used by the NAT Gateway."
}

output "egress_subnet_id" {
  value       = aws_subnet.egress.id
  description = "Egress public subnet id (where the NAT Gateway lives)."
}

output "egress_route_table_id" {
  value       = aws_route_table.egress.id
  description = "Egress route table id."
}
