output "instance_ids" {
  value       = aws_instance.this[*].id
  description = "EC2 instance ids, one per instance_count. Use for `aws ssm start-session --target <id>`."
}

output "private_ips" {
  value       = aws_instance.this[*].private_ip
  description = "AWS-assigned private IPs, one per instance."
}

output "public_ips" {
  value       = aws_instance.this[*].public_ip
  description = "Public IPs where one was assigned, one per instance (entries are null when none)."
}

output "data_volume_ids" {
  value       = aws_ebs_volume.data[*].id
  description = "Data EBS volume ids, one per instance, or an empty list when no data volumes were created."
}

output "ami_id" {
  value       = local.resolved_ami_id
  description = "AMI id the instance uses (resolved from ami_id or the ami_name_filter lookup); pinned via lifecycle.ignore_changes."
}

output "ami_name_filter" {
  value       = local.ami_name_filter
  description = "Effective AMI name filter used for the lookup (the override or the Ubuntu 24.04 filter derived from ami_architecture)."
}
