output "secret_arn" {
  description = "ARN of the secret (untuk IAM policy reference)"
  value       = aws_secretsmanager_secret.this.arn
}

output "secret_name" {
  description = "Secret name (untuk Ansible fetch via aws secretsmanager get-secret-value)"
  value       = aws_secretsmanager_secret.this.name
}
