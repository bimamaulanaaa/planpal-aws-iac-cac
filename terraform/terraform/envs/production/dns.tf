locals {
  nats_a_private_fqdn = "nats-a.${var.private_dns_subdomain}.${var.private_zone_name}"
  nats_b_private_fqdn = "nats-b.${var.private_dns_subdomain}.${var.private_zone_name}"
}

resource "aws_route53_record" "nats_a" {
  zone_id = data.terraform_remote_state.global.outputs.private_zone_id
  name    = local.nats_a_private_fqdn
  type    = "A"
  ttl     = 60
  records = [module.nats_a.private_ips[0]]
}

resource "aws_route53_record" "nats_b" {
  zone_id = data.terraform_remote_state.global.outputs.private_zone_id
  name    = local.nats_b_private_fqdn
  type    = "A"
  ttl     = 60
  records = [module.nats_b.private_ips[0]]
}

resource "aws_route53_record" "public_app" {
  zone_id = data.terraform_remote_state.global.outputs.public_zone_id
  name    = var.public_fqdn
  type    = "A"

  alias {
    name                   = module.alb.alb_dns_name
    zone_id                = module.alb.alb_zone_id
    evaluate_target_health = true
  }
}
