output "subnet_id" {
  value       = aws_subnet.test.id
  description = "Test subnet id the ec2 module launches into."
}

output "availability_zone" {
  value       = aws_subnet.test.availability_zone
  description = "AZ of the test subnet (data volumes are AZ-scoped)."
}

output "security_group_id" {
  value       = aws_security_group.test.id
  description = "Test security group id for the instance."
}
