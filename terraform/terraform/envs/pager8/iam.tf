locals {
  ec2_assume_role_doc = {
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  }

  app_access_policy_doc = {
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ReadAppSecrets"
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret",
        ]
        Resource = [
          "arn:aws:secretsmanager:${var.region}:${var.aws_account_id}:secret:${local.name_prefix}-*",
          "arn:aws:secretsmanager:${var.region}:${var.aws_account_id}:secret:${var.observability_mtls_secret_name}*",
        ]
      },
      {
        Sid    = "ReadWriteArtifacts"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:ListBucket",
        ]
        Resource = [
          module.s3_artifacts.bucket_arn,
          "${module.s3_artifacts.bucket_arn}/*",
        ]
      },
      {
        Sid    = "SsmSessionManager"
        Effect = "Allow"
        Action = [
          "ssm:UpdateInstanceInformation",
          "ssmmessages:CreateControlChannel",
          "ssmmessages:CreateDataChannel",
          "ssmmessages:OpenControlChannel",
          "ssmmessages:OpenDataChannel",
          "ec2messages:GetMessages",
          "ec2messages:AcknowledgeMessage",
          "ec2messages:SendReply",
          "ec2messages:GetEndpoint",
          "ec2messages:FailMessage",
        ]
        Resource = "*"
      },
    ]
  }
}

module "iam" {
  source = "../../modules/iam"

  providers = {
    aws                 = aws
    aws.no_default_tags = aws.no_default_tags
  }

  policy_name = "${local.name_prefix}-app-access"

  role_names = {
    api = "${local.name_prefix}-role-ec2-api"
  }

  instance_profile_names = {
    api = "${local.name_prefix}-instance-profile-api"
  }

  permissions_boundary_arn = var.iam_permissions_boundary_arn
  policy                   = local.app_access_policy_doc
  assume_role_policy       = local.ec2_assume_role_doc
}
