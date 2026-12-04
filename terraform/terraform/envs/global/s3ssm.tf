module "ssm_bucket" {
  source = "../../modules/s3"

  bucket_name = "${var.project}-ansible-ssm"
  component   = "cac"
}
