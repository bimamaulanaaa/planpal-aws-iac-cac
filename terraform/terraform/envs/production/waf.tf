module "waf" {
  source = "../../modules/waf"

  name    = "${var.project}-${var.env}-alb"
  alb_arn = module.alb.alb_arn

  # 2000 req / 5 min / IP is the AWS-recommended starting rate for public web
  # apps. Tune down (e.g. 500) for stricter enforcement after observing traffic.
  rate_limit_per_5min = 2000

  # Module currently keeps AWS managed rules in COUNT mode (log-only). To flip
  # enforcement on, edit modules/waf/main.tf and change every
  # `override_action { count {} }` to `override_action { none {} }`, then
  # `atlantis apply -p production`. Rate-limit rule always blocks regardless.

  tags = local.tags
}
