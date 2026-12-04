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
          "arn:aws:secretsmanager:${var.region}:${var.aws_account_id}:secret:${var.project}-observability-mtls*",
          "arn:aws:secretsmanager:${var.region}:${var.aws_account_id}:secret:rds!db-*",
        ]
      },
      {
        Sid    = "SyncBackendSecretFromRDS"
        Effect = "Allow"
        Action = [
          "secretsmanager:PutSecretValue",
        ]
        Resource = [
          "arn:aws:secretsmanager:${var.region}:${var.aws_account_id}:secret:${local.name_prefix}-secret-backend*",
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
      {
        Sid    = "InvokeBedrockModels"
        Effect = "Allow"
        Action = [
          "bedrock:InvokeModel",
          "bedrock:InvokeModelWithResponseStream",
          "bedrock:ListFoundationModels",
          "bedrock:GetFoundationModel",
        ]
        Resource = [
          "arn:aws:bedrock:${var.region}::foundation-model/*",
        ]
      },
      {
        Sid    = "SendTransactionalEmail"
        Effect = "Allow"
        Action = [
          "ses:SendEmail",
          "ses:SendRawEmail",
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "ses:FromAddress" = "*@${var.ses_from_domain}"
          }
        }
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
    backend = "${local.name_prefix}-role-ec2-backend"
    web     = "${local.name_prefix}-role-ec2-web"
    nats    = "${local.name_prefix}-role-ec2-nats"
  }

  instance_profile_names = {
    backend = "${local.name_prefix}-instance-profile-backend"
    web     = "${local.name_prefix}-instance-profile-web"
    nats    = "${local.name_prefix}-instance-profile-nats"
  }

  permissions_boundary_arn = var.iam_permissions_boundary_arn
  policy                   = local.app_access_policy_doc
  assume_role_policy       = local.ec2_assume_role_doc
}
