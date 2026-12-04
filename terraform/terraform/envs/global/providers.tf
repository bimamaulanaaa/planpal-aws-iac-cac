provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = var.project
      Env       = "global"
      Component = var.component
      ManagedBy = "terraform"
      Owner     = "Platform"
    }
  }
}
