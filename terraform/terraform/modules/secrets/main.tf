resource "aws_secretsmanager_secret" "this" {
  name                    = var.secret_name
  recovery_window_in_days = var.recovery_window_in_days
  tags = {
    Name      = var.secret_name
    Component = var.component
  }
}

resource "aws_secretsmanager_secret_version" "this" {
  secret_id     = aws_secretsmanager_secret.this.id
  secret_string = jsonencode(var.secrets_data)

  lifecycle {
    ignore_changes = [secret_string]
  }
}
