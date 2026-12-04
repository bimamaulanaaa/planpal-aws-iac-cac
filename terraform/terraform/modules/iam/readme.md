# modules/iam

Shared IAM building blocks for PlanPal: one app-access policy plus a set of EC2 roles and matching instance profiles (web, backend, etc.) that consumers attach to their instances.

## What it creates

| Resource | Purpose |
|---|---|
| `aws_iam_policy.app_access` | Shared app-access policy built from `var.policy`. |
| `aws_iam_role.this` (for_each) | One role per entry in `var.role_names`, each with `var.assume_role_policy` as trust and the cohort permissions boundary attached. |
| `aws_iam_role_policy_attachment.app_access` | Attaches the shared policy to every role. |
| `aws_iam_instance_profile.this` (for_each) | One instance profile per entry in `var.instance_profile_names`, wrapping the matching role. |

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `policy_name` | `string` | (required) | Full IAM policy name (caller composes). |
| `role_names` | `map(string)` | (required) | Map of role key -> full IAM role name. Keys (e.g. `web`/`backend`) are reused as the `Role` tag. |
| `instance_profile_names` | `map(string)` | (required) | Map of role key -> full instance-profile name. Keys must match `var.role_names`. |
| `permissions_boundary_arn` | `string` | `null` | IAM boundary ARN attached to every role (required for cohort accounts). |
| `policy` | `any` | (required) | IAM policy document (map) for the shared app-access policy. |
| `assume_role_policy` | `any` | (required) | Trust policy document (map) used by every role. |
| `component` | `string` | `"iam"` | Value for the `Component` tag applied to IAM roles and instance profiles. |

## Outputs

| Name | Description |
|---|---|
| `role_names` | Map of role key -> role name. |
| `role_arns` | Map of role key -> role ARN. |
| `instance_profile_names` | Map of role key -> instance-profile name (attach to EC2). |
| `instance_profile_arns` | Map of role key -> instance-profile ARN. |
| `policy_arn` | ARN of the shared app-access policy. |

## Example

```hcl
module "iam" {
  source = "../../modules/iam"

  policy_name = "planpal-stg-app-access"

  role_names = {
    web     = "planpal-stg-role-ec2-web"
    backend = "planpal-stg-role-ec2-backend"
  }

  instance_profile_names = {
    web     = "planpal-stg-instance-profile-web"
    backend = "planpal-stg-instance-profile-backend"
  }

  permissions_boundary_arn = data.aws_iam_policy.boundary.arn
  policy                   = local.app_access_policy
  assume_role_policy       = local.ec2_trust_policy
}
```
