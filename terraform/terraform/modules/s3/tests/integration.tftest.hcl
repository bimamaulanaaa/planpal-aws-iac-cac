provider "aws" {
  region = "ap-southeast-3"
}

variables {
  bucket_name = "g8-pp-test-s3-${formatdate("YYYYMMDDhhmmss", timestamp())}"
}

run "bucket_provisioned" {
  command = apply

  assert {
    condition     = output.bucket_id == var.bucket_name
    error_message = "bucket_id output should equal the requested bucket name"
  }

  assert {
    condition     = can(regex("^arn:aws:s3:::", output.bucket_arn))
    error_message = "bucket_arn output should be a valid S3 ARN"
  }
}

run "versioning_persists_after_apply" {
  command = apply

  assert {
    condition     = aws_s3_bucket_versioning.this.versioning_configuration[0].status == "Enabled"
    error_message = "Versioning status should persist as Enabled after apply"
  }
}

run "encryption_config_persists_after_apply" {
  command = apply

  assert {
    condition     = contains([for r in aws_s3_bucket_server_side_encryption_configuration.this.rule : r.apply_server_side_encryption_by_default[0].sse_algorithm], "AES256")
    error_message = "Default SSE algorithm should persist as AES256 after apply"
  }
}

run "public_access_block_persists_after_apply" {
  command = apply

  assert {
    condition = (
      aws_s3_bucket_public_access_block.this.block_public_acls &&
      aws_s3_bucket_public_access_block.this.block_public_policy &&
      aws_s3_bucket_public_access_block.this.ignore_public_acls &&
      aws_s3_bucket_public_access_block.this.restrict_public_buckets
    )
    error_message = "All public access block settings should remain enabled after apply"
  }
}
