data "aws_iam_policy" "learner_boundary" {
  name = "LearnerRoleBoundary-Ch1"
}

data "aws_iam_policy" "ssm_instance_core" {
  name = "planpal-policy-ssm-instance-core"
}

locals {
  ec2_assume_role = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tooling_services = ["openvpn", "sonarqube", "observability", "jenkins", "ai-runner"]
}

resource "aws_iam_role" "tooling" {
  for_each = toset(local.tooling_services)

  name                 = "${var.project}-role-${each.value}"
  assume_role_policy   = local.ec2_assume_role
  permissions_boundary = data.aws_iam_policy.learner_boundary.arn

  tags = {
    Name      = "${var.project}-role-${each.value}"
    Component = "iam"
    Role      = each.value
  }

  lifecycle {
    ignore_changes = [description]
  }
}

resource "aws_iam_role_policy_attachment" "tooling_ssm" {
  for_each = aws_iam_role.tooling

  role       = each.value.name
  policy_arn = data.aws_iam_policy.ssm_instance_core.arn
}

resource "aws_iam_policy" "sonarqube_extra" {
  name        = "${var.project}-policy-sonarqube-extra"
  description = "SonarQube: artifact bucket read + sonarqube secrets read."

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["s3:GetObject", "s3:ListBucket"]
        Resource = [
          "arn:aws:s3:::${var.project}-*-artifacts-*",
          "arn:aws:s3:::${var.project}-*-artifacts-*/*"
        ]
      },
      {
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
        Resource = "arn:aws:secretsmanager:${var.aws_region}:*:secret:${var.project}-sonarqube-*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "sonarqube_extra" {
  role       = aws_iam_role.tooling["sonarqube"].name
  policy_arn = aws_iam_policy.sonarqube_extra.arn
}

resource "aws_iam_policy" "observability_extra" {
  name        = "${var.project}-policy-observability-extra"
  description = "Observability: SSM bucket RW + Grafana/observability secrets read."

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["s3:GetObject", "s3:PutObject", "s3:ListBucket"]
        Resource = [
          "arn:aws:s3:::${module.ssm_bucket.bucket_id}",
          "arn:aws:s3:::${module.ssm_bucket.bucket_id}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
        Resource = [
          "arn:aws:secretsmanager:${var.aws_region}:*:secret:${var.project}-grafana-admin-credentials*",
          "arn:aws:secretsmanager:${var.aws_region}:*:secret:${var.project}-observability-*"
        ]
      }
    ]
  })
}

resource "aws_iam_policy" "jenkins_extra" {
  name        = "${var.project}-policy-jenkins-extra"
  description = "Jenkins CI: read project secrets, publish artifacts to S3, run Ansible over SSM."

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "SecretsRead"
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
        Resource = "arn:aws:secretsmanager:${var.aws_region}:*:secret:${var.project}-*"
      },
      {
        Sid    = "ArtifactBucketRW"
        Effect = "Allow"
        Action = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject", "s3:ListBucket", "s3:GetObjectTagging"]
        Resource = [
          "arn:aws:s3:::${var.project}-*artifacts*",
          "arn:aws:s3:::${var.project}-*artifacts*/*",
          "arn:aws:s3:::${module.ssm_bucket.bucket_id}",
          "arn:aws:s3:::${module.ssm_bucket.bucket_id}/*"
        ]
      },
      {
        Sid    = "AnsibleDynamicInventory"
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeRegions",
          "ec2:DescribeTags",
          "ec2:DescribeInstanceStatus"
        ]
        Resource = "*"
      },
      {
        Sid    = "AnsibleSSMTransport"
        Effect = "Allow"
        Action = [
          "ssm:StartSession",
          "ssm:TerminateSession",
          "ssm:ResumeSession",
          "ssm:DescribeSessions",
          "ssm:GetConnectionStatus",
          "ssm:SendCommand",
          "ssm:GetCommandInvocation"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "observability_extra" {
  role       = aws_iam_role.tooling["observability"].name
  policy_arn = aws_iam_policy.observability_extra.arn
}

resource "aws_iam_role_policy_attachment" "jenkins_extra" {
  role       = aws_iam_role.tooling["jenkins"].name
  policy_arn = aws_iam_policy.jenkins_extra.arn
}

resource "aws_iam_policy" "ai_runner_extra" {
  name        = "${var.project}-policy-ai-runner-extra"
  description = "AI runner (Jenkins agent on institute VPN): pull ai-cicd image from ECR + read ai-runner secrets (VPN config)."

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "EcrAuth"
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = "*"
      },
      {
        Sid    = "EcrPull"
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage"
        ]
        Resource = "arn:aws:ecr:${var.aws_region}:*:repository/ai-cicd"
      },
      {
        Sid      = "AiRunnerSecretsRead"
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
        Resource = "arn:aws:secretsmanager:${var.aws_region}:*:secret:${var.project}-ai-runner-*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ai_runner_extra" {
  role       = aws_iam_role.tooling["ai-runner"].name
  policy_arn = aws_iam_policy.ai_runner_extra.arn
}

# ai-runner also runs Jenkins CI/CD stages (Docker aws-cli agents route here via
# AGENT_LABEL). Give it the same S3 artifact / secrets / SSM permissions the
# Jenkins controller has, so publish + deploy stages don't 403 on IMDS creds.
resource "aws_iam_role_policy_attachment" "ai_runner_jenkins_extra" {
  role       = aws_iam_role.tooling["ai-runner"].name
  policy_arn = aws_iam_policy.jenkins_extra.arn
}

resource "aws_iam_instance_profile" "tooling" {
  for_each = aws_iam_role.tooling

  name = "${var.project}-profile-${each.key}"
  role = each.value.name
}
