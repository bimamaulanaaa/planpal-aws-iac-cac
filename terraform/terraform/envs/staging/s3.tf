module "s3_artifacts" {
  source = "../../modules/s3"

  bucket_name       = "${local.name_prefix}-artifacts-${var.aws_account_id}"
  component         = "storage"
  versioning_status = "Enabled"
}
