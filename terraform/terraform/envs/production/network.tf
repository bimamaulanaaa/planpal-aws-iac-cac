module "subnets" {
  source = "../../modules/subnets"

  name_prefix = local.name_prefix
  tags        = local.tags

  vpc = {
    id                  = data.terraform_remote_state.global.outputs.vpc_id
    internet_gateway_id = data.terraform_remote_state.global.outputs.internet_gateway_id
    nat_gateway_id      = data.terraform_remote_state.global.outputs.nat_gateway_id
  }

  public_subnets  = var.public_subnets
  private_subnets = var.private_subnets
}
