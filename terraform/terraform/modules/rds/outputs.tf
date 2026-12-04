output "endpoint" {
  value       = aws_db_instance.this.endpoint
  description = "RDS endpoint (host:port)."
}

output "address" {
  value       = aws_db_instance.this.address
  description = "RDS host (no port)."
}

output "port" {
  value       = aws_db_instance.this.port
  description = "RDS port."
}

output "database_name" {
  value       = aws_db_instance.this.db_name
  description = "Initial database name."
}

output "master_username" {
  value       = aws_db_instance.this.username
  description = "Master username (password lives only in the AWS-managed Secrets Manager secret)."
}

output "master_secret_arn" {
  value       = aws_db_instance.this.master_user_secret[0].secret_arn
  description = "ARN of the AWS-managed Secrets Manager secret holding {username, password}."
}

output "master_secret_name" {
  value       = element(split(":", aws_db_instance.this.master_user_secret[0].secret_arn), length(split(":", aws_db_instance.this.master_user_secret[0].secret_arn)) - 1)
  description = "Name of the AWS-managed Secrets Manager secret."
}

output "master_kms_key_id" {
  value       = aws_db_instance.this.master_user_secret[0].kms_key_id
  description = "KMS key used to encrypt the managed master password secret."
}

output "subnet_group_name" {
  value       = aws_db_subnet_group.this.name
  description = "DB subnet group name."
}

output "parameter_group_name" {
  value       = aws_db_parameter_group.this.name
  description = "DB parameter group name (handle for future tuning)."
}

output "instance_id" {
  value       = aws_db_instance.this.id
  description = "RDS instance identifier."
}

output "instance_arn" {
  value       = aws_db_instance.this.arn
  description = "RDS instance ARN (for IAM policy references)."
}
