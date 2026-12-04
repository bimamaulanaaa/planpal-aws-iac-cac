locals {
  name_prefix = "${var.project}-${var.name_token}"
  tags = {
    Project   = var.project
    Env       = var.env
    Owner     = "Platform"
    ManagedBy = "terraform"
  }

  vpc_id              = data.terraform_remote_state.global.outputs.vpc_id
  internet_gateway_id = data.terraform_remote_state.global.outputs.internet_gateway_id
  nat_gateway_id      = data.terraform_remote_state.global.outputs.nat_gateway_id
}
