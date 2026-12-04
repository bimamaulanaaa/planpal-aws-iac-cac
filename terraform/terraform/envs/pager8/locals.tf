locals {
  name_prefix = "${var.project}-pager8"

  tags = {
    Project   = var.project
    Env       = var.env
    Component = var.component
    Owner     = "Platform"
    ManagedBy = "terraform"
  }
}
