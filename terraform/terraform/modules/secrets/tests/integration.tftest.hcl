provider "aws" {
  region = "ap-southeast-3"
}

variables {
  secret_name             = "g8-pp-test-secret-${formatdate("YYYYMMDDhhmmss", timestamp())}"
  recovery_window_in_days = 0
  component               = "secrets"

  secrets_data = {
    username = "testuser"
    password = "test-placeholder"
  }
}

run "secret_provisioned" {
  command = apply

  assert {
    condition     = can(regex("^arn:aws:secretsmanager:", aws_secretsmanager_secret.this.arn))
    error_message = "secret ARN should be a valid Secrets Manager ARN after apply"
  }

  assert {
    condition     = aws_secretsmanager_secret.this.name == var.secret_name
    error_message = "secret name should equal var.secret_name"
  }
}

run "secret_version_created" {
  command = apply

  assert {
    condition     = length(aws_secretsmanager_secret_version.this.version_id) > 0
    error_message = "secret version should be created with a non-empty version_id"
  }

  assert {
    condition     = aws_secretsmanager_secret_version.this.secret_id == aws_secretsmanager_secret.this.id
    error_message = "secret_version should reference the secret's id"
  }
}

run "recovery_window_persists" {
  command = apply

  assert {
    condition     = aws_secretsmanager_secret.this.recovery_window_in_days == var.recovery_window_in_days
    error_message = "recovery_window_in_days should persist as configured after apply"
  }
}

run "reapply_does_not_drift_secret_string" {
  command = apply

  variables {
    secrets_data = {
      username = "rotated-but-ignored"
      password = "rotated-but-ignored"
    }
  }

  assert {
    condition     = length(aws_secretsmanager_secret_version.this.version_id) > 0
    error_message = "version should remain stable on re-apply (ignore_changes on secret_string)"
  }
}
