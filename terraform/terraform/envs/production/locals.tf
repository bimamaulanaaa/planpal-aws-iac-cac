locals {
  name_prefix = "${var.project}-${var.name_token}"

  tags = {
    Project   = var.project
    Env       = var.env
    Owner     = "Platform"
    ManagedBy = "terraform"
  }
}
