provider "aws" {
  region                      = "ap-southeast-3"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  access_key                  = "mock-access-key"
  secret_key                  = "mock-secret-key"
}

variables {
  bucket_name = "planpal-test-artifacts"
}

run "bucket_name_matches_input" {
  command = plan

  assert {
    condition     = aws_s3_bucket.this.bucket == var.bucket_name
    error_message = "Bucket name should equal var.bucket_name"
  }
}

run "name_and_component_tag_set" {
  command = plan

  assert {
    condition     = aws_s3_bucket.this.tags["Name"] == var.bucket_name
    error_message = "Name tag should equal bucket_name"
  }

  assert {
    condition     = aws_s3_bucket.this.tags["Component"] == "storage"
    error_message = "Component tag must be 'storage'"
  }
}

run "versioning_enabled" {
  command = plan

  assert {
    condition     = aws_s3_bucket_versioning.this.versioning_configuration[0].status == "Enabled"
    error_message = "Versioning must be Enabled"
  }
}

run "encryption_uses_aes256" {
  command = plan

  assert {
    condition     = contains([for r in aws_s3_bucket_server_side_encryption_configuration.this.rule : r.apply_server_side_encryption_by_default[0].sse_algorithm], "AES256")
    error_message = "Encryption algorithm must be AES256"
  }
}

run "force_destroy_defaults_false" {
  command = plan

  assert {
    condition     = aws_s3_bucket.this.force_destroy == false
    error_message = "force_destroy must default to false"
  }
}

run "public_access_fully_blocked" {
  command = plan

  assert {
    condition     = aws_s3_bucket_public_access_block.this.block_public_acls == true
    error_message = "block_public_acls must be true"
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.this.block_public_policy == true
    error_message = "block_public_policy must be true"
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.this.ignore_public_acls == true
    error_message = "ignore_public_acls must be true"
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.this.restrict_public_buckets == true
    error_message = "restrict_public_buckets must be true"
  }
}
