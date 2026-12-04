provider "aws" {
  region              = var.region
  allowed_account_ids = [var.aws_account_id]

  default_tags {
    tags = {
      Project   = var.project
      Env       = var.env
      Component = var.component
      Owner     = "Platform"
      ManagedBy = "terraform"
    }
  }
}

provider "aws" {
  alias               = "no_default_tags"
  region              = var.region
  allowed_account_ids = [var.aws_account_id]
}
