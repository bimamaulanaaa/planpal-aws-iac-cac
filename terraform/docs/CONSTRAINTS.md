# Learner-account constraints (Ch1)

Account facts and AWS-side limits that constrain the PlanPal Terraform regardless of how
the stack is built. These are not derivable from the code — they come from the program's
learner account and from problems hit during the first build. Treat them as inputs to the
rebuild.

## Account & region
| Item | Value |
|------|-------|
| Account | `123456789012` |
| Region | `ap-southeast-3` (Jakarta), 2 AZs (`3a`, `3b`) |
| AWS profile | `AWS-Learners-Permission-123456789012` (`export AWS_PROFILE=...`) |
| State bucket | `planpal-tfstate-123456789012` (in `ap-southeast-3`) |
| Shared VPC | `vpc-0a88d76ecbe3bd0ac` (`learner-vpc`, `172.31.0.0/16`) — a new `172.28.0.0/16` layer is planned for the shared-account deploy |

## The four learner policies
| Policy | Role |
|--------|------|
| `LearnerManagedPolicy-Ch1` | Grants what we CAN do (EC2/S3/IAM/RDS/Bedrock/SES/WAF/… in `ap-southeast-3`) |
| `LearnerOpsPolicy-Ch1` | Observability, SSM, security, cost (limited detail) |
| `LearnerDenyPolicy-Ch1` | Explicit denies that override Allow (see below) |
| `LearnerRoleBoundary-Ch1` | **Permissions boundary required on every role we create** |

## What `LearnerRoleBoundary-Ch1` allows (verified by reading the JSON, 2026-06-14)
- **`ap-southeast-3`:** `ec2:*`, `s3:*`, `secretsmanager:*`, `ssm:*`, `ssmmessages:*`,
  `ec2messages:*`, `sns:*`, `lambda:*`, `events:*`, `scheduler:*`, `rds:*`, `ses:*`, `sqs:*`,
  `autoscaling:*`, `elasticache:*`.
- **All regions:** `wafv2:*`, `cloudfront:*`, `acm:*`, Cost Explorer reads, Bedrock invoke +
  describe actions.

## What is actually blocked (and the workaround)
| Blocked | Impact | Workaround |
|---------|--------|------------|
| `cloudwatch:*` | No metric export | Ask admin to add `cloudwatch:PutMetricData` to the boundary; until then no CloudWatch metrics |
| `iam:SimulatePrincipalPolicy` / `SimulateCustomPolicy` | Can't simulate IAM | Read policy JSON directly with `aws iam get-policy-version` |
| `bedrock:PutUseCaseForModelAccess` | Can't submit the Anthropic use-case form | Use **DeepSeek V3.2** (`deepseek.v3.2`) as the primary model (no form); or have an admin submit |
| `iam:CreateRole` without a boundary | Role creation fails | Set `permissions_boundary = LearnerRoleBoundary-Ch1` on **every** `aws_iam_role` |
| `iam:TagInstanceProfile` | Tagging an instance profile fails | Create `aws_iam_instance_profile` via a second provider alias (e.g. `aws.no_default_tags`) with **no** `default_tags`, so the profile stays untagged |
| `iam:UpdateRoleDescription` | Role description drift errors | `lifecycle { ignore_changes = [description] }` on roles |
| AWS-managed policy attach (some) | Denied | Use customer-managed policies (e.g. an `ssm-core` policy instead of the AWS-managed one) |

## Build gotchas worth not re-discovering
- **ASG instance tags:** the provider `default_tags` do **not** apply to instances launched by
  an Auto Scaling Group. Declare each tag explicitly on the ASG with `propagate_at_launch = true`
  (a `dynamic "tag"` block).
- **AMI / SSM agent:** `al2023-ami-*-x86_64` with `most_recent = true` also matches the
  **minimal** AL2023 variant, which ships **without** `amazon-ssm-agent` — instances come up
  healthy but stay `Offline` in SSM (`TargetNotConnected`). Use **Ubuntu 24.04 LTS**
  (Canonical, owner `099720109477`, name `ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*`),
  which bundles the agent via snap. If you must use AL2023, filter `al2023-ami-2023.*-x86_64`
  (never the bare `al2023-ami-*`).
- **WAF logging:** keep it disabled by default — the natural sink (CloudWatch) is blocked, and
  it avoids unnecessary cost. Re-enable once a logging destination exists.

## Bedrock model access
DeepSeek V3.2 (`deepseek.v3.2`) is the primary model because it needs no use-case form. Claude
(Anthropic) model access requires `bedrock:PutUseCaseForModelAccess`, which the learner SSO
permission set cannot submit — keep Anthropic ARNs in the IAM policy for future use but don't
depend on them being grantable from this account.
