provider "aws" {
  region = "ap-southeast-3"
}

variables {
  policy_name = "g8-pp-test-policy-${formatdate("YYYYMMDDhhmmss", timestamp())}"

  role_names = {
    web     = "g8-pp-test-role-web-${formatdate("YYYYMMDDhhmmss", timestamp())}"
    backend = "g8-pp-test-role-backend-${formatdate("YYYYMMDDhhmmss", timestamp())}"
  }

  instance_profile_names = {
    web     = "g8-pp-test-profile-web-${formatdate("YYYYMMDDhhmmss", timestamp())}"
    backend = "g8-pp-test-profile-backend-${formatdate("YYYYMMDDhhmmss", timestamp())}"
  }

  permissions_boundary_arn = "arn:aws:iam::123456789012:policy/LearnerRoleBoundary-Ch1"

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

run "roles_and_policy_provisioned" {
  command = apply

  assert {
    condition     = alltrue([for k, v in output.role_arns : can(regex("^arn:aws:iam::[0-9]+:role/", v))])
    error_message = "Every role_arns value should be a valid IAM role ARN"
  }

  assert {
    condition     = can(regex("^arn:aws:iam::[0-9]+:policy/", output.policy_arn))
    error_message = "policy_arn should be a valid IAM policy ARN"
  }
}

run "instance_profiles_provisioned" {
  command = apply

  assert {
    condition     = alltrue([for k, v in output.instance_profile_arns : can(regex("^arn:aws:iam::[0-9]+:instance-profile/", v))])
    error_message = "Every instance_profile_arns value should be a valid instance profile ARN"
  }

  assert {
    condition     = length(output.instance_profile_names) == length(var.instance_profile_names)
    error_message = "Should create one instance profile per input key"
  }
}

run "policy_attached_and_boundary_applied" {
  command = apply

  assert {
    condition     = length(aws_iam_role_policy_attachment.app_access) == length(var.role_names)
    error_message = "Should attach the app-access policy to every role after apply"
  }

  assert {
    condition     = aws_iam_role.this["web"].permissions_boundary == var.permissions_boundary_arn
    error_message = "permissions_boundary should be applied to roles"
  }
}
