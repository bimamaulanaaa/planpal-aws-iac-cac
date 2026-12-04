provider "aws" {
  region                      = "ap-southeast-3"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  access_key                  = "mock-access-key"
  secret_key                  = "mock-secret-key"
}

provider "aws" {
  alias                       = "no_default_tags"
  region                      = "ap-southeast-3"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  access_key                  = "mock-access-key"
  secret_key                  = "mock-secret-key"
}

variables {
  policy_name = "planpal-test-policy"

  role_names = {
    web      = "planpal-test-role-web"
    backend  = "planpal-test-role-backend"
    stateful = "planpal-test-role-stateful"
  }

  instance_profile_names = {
    web      = "planpal-test-profile-web"
    backend  = "planpal-test-profile-backend"
    stateful = "planpal-test-profile-stateful"
  }

  policy = {
    Version = "2012-10-17"
    Statement = [{
      Sid      = "TestAllow"
      Effect   = "Allow"
      Action   = ["s3:GetObject"]
      Resource = ["*"]
    }]
  }

  assume_role_policy = {
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  }
}

run "policy_name_matches_input" {
  command = plan

  assert {
    condition     = aws_iam_policy.app_access.name == var.policy_name
    error_message = "Policy name must equal var.policy_name"
  }
}

run "policy_is_jsonencoded" {
  command = plan

  assert {
    condition     = aws_iam_policy.app_access.policy == jsonencode(var.policy)
    error_message = "Policy body must be jsonencode(var.policy)"
  }
}

run "creates_one_role_per_input_key" {
  command = plan

  assert {
    condition     = length(aws_iam_role.this) == length(var.role_names)
    error_message = "Should create one role per role_names entry"
  }
}

run "role_name_matches_map_value" {
  command = plan

  assert {
    condition     = aws_iam_role.this["web"].name == var.role_names["web"]
    error_message = "Role 'web' name should equal role_names['web']"
  }

  assert {
    condition     = aws_iam_role.this["backend"].name == var.role_names["backend"]
    error_message = "Role 'backend' name should equal role_names['backend']"
  }
}

run "role_tags_include_role_key" {
  command = plan

  assert {
    condition     = aws_iam_role.this["web"].tags["Role"] == "web"
    error_message = "Role tag must include the role key (e.g. 'web')"
  }

  assert {
    condition     = aws_iam_role.this["web"].tags["Component"] == "iam"
    error_message = "Component tag must be 'iam'"
  }
}

run "creates_one_attachment_per_role" {
  command = plan

  assert {
    condition     = length(aws_iam_role_policy_attachment.app_access) == length(var.role_names)
    error_message = "Should create one policy attachment per role"
  }
}

run "creates_one_instance_profile_per_input_key" {
  command = plan

  assert {
    condition     = length(aws_iam_instance_profile.this) == length(var.instance_profile_names)
    error_message = "Should create one instance profile per instance_profile_names entry"
  }

  assert {
    condition     = aws_iam_instance_profile.this["web"].name == var.instance_profile_names["web"]
    error_message = "Instance profile 'web' name should match input"
  }
}

run "permissions_boundary_applied_when_set" {
  command = plan

  variables {
    permissions_boundary_arn = "arn:aws:iam::123456789012:policy/LearnerRoleBoundary-Ch1"
  }

  assert {
    condition     = aws_iam_role.this["web"].permissions_boundary == "arn:aws:iam::123456789012:policy/LearnerRoleBoundary-Ch1"
    error_message = "permissions_boundary should be applied when provided"
  }
}
