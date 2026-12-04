data "terraform_remote_state" "global" {
  backend = "s3"

  config = {
    bucket = var.global_state_bucket
    key    = var.global_state_key
    region = var.region
  }
}

data "aws_region" "current" {}
