provider "aws" {
  region                      = "ap-southeast-3"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  access_key                  = "mock-access-key"
  secret_key                  = "mock-secret-key"
}

variables {
  secret_name = "planpal-test-secret"
  secrets_data = {
    username = "test-user"
    password = "test-password"
  }
}

run "secret_name_matches_input" {
  command = plan

  assert {
    condition     = aws_secretsmanager_secret.this.name == var.secret_name
    error_message = "Secret name should equal var.secret_name"
  }
}

run "tags_set_correctly" {
  command = plan

  assert {
    condition     = aws_secretsmanager_secret.this.tags["Name"] == var.secret_name
    error_message = "Name tag should equal secret_name"
  }

  assert {
    condition     = aws_secretsmanager_secret.this.tags["Component"] == "secrets"
    error_message = "Component tag must be 'secrets'"
  }
}

run "secret_string_is_jsonencoded" {
  command = plan

  assert {
    condition     = aws_secretsmanager_secret_version.this.secret_string == jsonencode(var.secrets_data)
    error_message = "secret_string must be jsonencode(var.secrets_data)"
  }
}
