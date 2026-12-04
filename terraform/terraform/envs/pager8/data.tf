data "terraform_remote_state" "global" {
  backend = "s3"
  config = {
    bucket = var.global_state_bucket
    key    = var.global_state_key
    region = var.region
  }
}

data "terraform_remote_state" "production" {
  backend = "s3"
  config = {
    bucket = var.production_state_bucket
    key    = var.production_state_key
    region = var.region
  }
}

data "aws_ami" "backend" {
  most_recent = true
  owners      = ["self"]

  filter {
    name   = "name"
    values = [var.backend_ami_name_pattern]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

data "aws_secretsmanager_secret_version" "rds_master" {
  secret_id = data.terraform_remote_state.production.outputs.rds_master_secret_arn
}
