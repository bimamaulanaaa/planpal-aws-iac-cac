# modules/secrets

A single AWS Secrets Manager secret seeded with a key-value map. The initial `secret_string` is written once; subsequent rotations are ignored so out-of-band changes (e.g. via the AWS console or Ansible) are not overwritten on the next `terraform apply`.

## What it creates

| Resource | Purpose |
|---|---|
| `aws_secretsmanager_secret.this` | The secret, named from `var.secret_name`, with `recovery_window_in_days` controlling the soft-delete window. |
| `aws_secretsmanager_secret_version.this` | Initial version seeded from `var.secrets_data` (JSON-encoded). `secret_string` is in `lifecycle.ignore_changes`. |

## Design notes

### `ignore_changes` on `secret_string`
The seed is for bootstrap only. Rotations and runtime updates should happen outside Terraform (e.g. an app or operator updating the secret via AWS APIs); ignoring `secret_string` keeps Terraform from clobbering those values.

### `recovery_window_in_days`
Defaults to `30` (production-safe). Set to `0` in staging/dev to allow instant delete when tearing down environments.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `secret_name` | `string` | (required) | Full Secrets Manager secret name (caller composes). |
| `secrets_data` | `map(string)` | (required, sensitive) | Map of key-value pairs to store in Secrets Manager (JSON-encoded into `secret_string`). |
| `component` | `string` | `"secrets"` | Value for the `Component` tag applied to the secret. |
| `recovery_window_in_days` | `number` | `30` | Days AWS waits before permanently deleting the secret. Use `0` for instant delete in stg/dev. |

## Outputs

| Name | Description |
|---|---|
| `secret_arn` | ARN of the secret (for IAM policy references). |
| `secret_name` | Secret name (for Ansible fetch via `aws secretsmanager get-secret-value`). |

## Example

```hcl
module "app_secrets" {
  source = "../../modules/secrets"

  secret_name = "planpal-stg-app"
  secrets_data = {
    DB_PASSWORD = "change-me-out-of-band"
    API_KEY     = "change-me-out-of-band"
  }

  recovery_window_in_days = 0
}
```
