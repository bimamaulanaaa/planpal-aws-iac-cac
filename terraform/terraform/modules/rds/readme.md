# rds

A Multi-AZ PostgreSQL RDS instance for PlanPal, with an AWS-managed master password, a custom parameter group, and sensible production-grade defaults. All tuning is exposed through a single `db_config` object whose fields are optional, so each environment overrides only what it needs.

## What it creates

| Resource | Purpose |
|---|---|
| `aws_db_subnet_group.this` | Private subnet group (>= 2 subnets in different AZs) where the DB lives |
| `aws_db_parameter_group.this` | Custom Postgres parameter group, a stable handle for future tuning |
| `aws_db_instance.this` | The PostgreSQL instance: encrypted storage, Multi-AZ, automated backups |

## Design notes

### AWS-managed master password
The module sets `manage_master_user_password = true`, which makes AWS generate the master password and store it in a Secrets Manager secret it creates automatically. The `password` argument is intentionally omitted: setting both an explicit password and the managed password conflicts. The secret's ARN, name, and KMS key are surfaced as outputs so consumers can grant read access and wire the credentials in without the password ever appearing in state as plaintext input.

### Custom parameter group
A dedicated `aws_db_parameter_group` is created instead of relying on the default group. It ships with default parameters today, but having a custom group gives a stable handle to tune Postgres later without recreating or detaching anything.

### Backup and maintenance windows (UTC)
`backup_window` and `maintenance_window` are expressed in UTC, as RDS requires. The defaults are chosen for the WIB (UTC+7) operating timezone:
- `backup_window` default `16:00-17:00` UTC is roughly `23:00-00:00` WIB.
- `maintenance_window` default `Sun:17:00-Sun:19:00` UTC is roughly `00:00-02:00` Monday WIB.

Override these per environment if a different low-traffic window applies.

### `master_secret_name` output
The Secrets Manager secret name is derived from the last colon-separated segment of the secret ARN (e.g. `rds!db-XXXX-YYYY`). The output splits the ARN on `:` and takes the final element, so consumers can reference the secret by name without parsing the ARN themselves.

## Inputs

| Name | Type | Description |
|---|---|---|
| `name_prefix` | `string` | Naming prefix used for identifiers and tags. Validated as non-empty only. |
| `network` | `object` | `private_subnet_ids` (>= 2 in different AZs, required by Multi-AZ) and `security_group_id` (SG allowing 5432 from the backend SG only). |
| `db_config` | `object` | RDS Postgres configuration. Every field is optional with prd-grade defaults; override only what each env needs. |

The `db_config` object covers engine version, compute and storage, the initial database (username, name, port), reliability (Multi-AZ, backup retention and window, maintenance window, deletion protection, final snapshot), and monitoring/maintenance flags. Validations enforce minimum storage (>= 20 GB), an allowed `storage_type`, and a port in the 1024-65535 range.

## Outputs

| Name | Description |
|---|---|
| `endpoint` | RDS endpoint (host:port). |
| `address` | RDS host without port. |
| `port` | RDS port. |
| `database_name` | Initial database name. |
| `master_username` | Master username; the password lives only in the AWS-managed secret. |
| `master_secret_arn` | ARN of the AWS-managed Secrets Manager secret holding `{username, password}`. |
| `master_secret_name` | Secret name, derived as the last segment of the ARN. |
| `master_kms_key_id` | KMS key encrypting the managed master password secret. |
| `subnet_group_name` | DB subnet group name. |
| `parameter_group_name` | DB parameter group name (handle for future tuning). |
| `instance_id` | RDS instance identifier. |
| `instance_arn` | RDS instance ARN (for IAM policy references). |
