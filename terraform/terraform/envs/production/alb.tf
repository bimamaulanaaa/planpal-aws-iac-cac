module "alb" {
  source = "../../modules/alb"

  name_prefix                = local.name_prefix
  tags                       = local.tags
  enable_deletion_protection = true

  alb_security_group_id = aws_security_group.alb.id
  public_subnet_ids     = values(module.subnets.public_subnet_ids)

  acm_certificate_arn  = data.terraform_remote_state.global.outputs.acm_certificate_arn
  web_target_group_arn = module.web.target_group_arn

  listener_rules = [
    {
      name             = "api"
      priority         = 100
      target_group_arn = module.backend.target_group_arn
      path_patterns    = ["/api/*"]
    }
  ]
}
