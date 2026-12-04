resource "aws_route53_record" "redis" {
  zone_id = data.terraform_remote_state.global.outputs.private_zone_id
  name    = "redis.${var.env}.${var.private_zone_name}"
  type    = "CNAME"
  ttl     = 60
  records = [module.redis_elasticache.primary_endpoint_address]
}

resource "aws_route53_record" "nats" {
  zone_id = data.terraform_remote_state.global.outputs.private_zone_id
  name    = "nats.${var.env}.${var.private_zone_name}"
  type    = "A"
  ttl     = 60
  records = [module.nats.private_ips[0]]
}

resource "aws_route53_record" "app" {
  zone_id = data.terraform_remote_state.global.outputs.public_zone_id
  name    = var.public_fqdn
  type    = "A"

  alias {
    name                   = module.alb.alb_dns_name
    zone_id                = module.alb.alb_zone_id
    evaluate_target_health = true
  }
}
