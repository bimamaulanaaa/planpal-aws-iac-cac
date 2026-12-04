# modules/s3

A single S3 bucket with versioning, default server-side encryption, and a Public Access Block. Defaults are production-safe (versioning Enabled, AES256, all four public-access flags `true`); every knob is overridable per environment.

## What it creates

| Resource | Purpose |
|---|---|
| `aws_s3_bucket.this` | The bucket itself, named from `var.bucket_name`. |
| `aws_s3_bucket_versioning.this` | Versioning configuration (`var.versioning_status`). |
| `aws_s3_bucket_server_side_encryption_configuration.this` | Default SSE rule using `var.sse_algorithm`. |
| `aws_s3_bucket_public_access_block.this` | Public Access Block with the four `block_*` / `ignore_*` / `restrict_*` flags. |

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `bucket_name` | `string` | (required) | Full S3 bucket name (caller composes from `name_prefix`). |
| `component` | `string` | `"storage"` | Value for the `Component` tag applied to the bucket. |
| `versioning_status` | `string` | `"Enabled"` | S3 versioning state. Valid: `Enabled`, `Suspended`. |
| `sse_algorithm` | `string` | `"AES256"` | Default server-side encryption algorithm applied to the bucket. |
| `block_public_acls` | `bool` | `true` | Public Access Block: block public ACLs on the bucket. |
| `block_public_policy` | `bool` | `true` | Public Access Block: block public bucket policies. |
| `ignore_public_acls` | `bool` | `true` | Public Access Block: ignore any public ACLs. |
| `restrict_public_buckets` | `bool` | `true` | Public Access Block: restrict public bucket policies. |

## Outputs

| Name | Description |
|---|---|
| `bucket_id` | Bucket name/id. |
| `bucket_arn` | Bucket ARN (for IAM policy references). |

## Example

```hcl
module "s3_assets" {
  source = "../../modules/s3"

  bucket_name = "planpal-stg-assets"
}
```
