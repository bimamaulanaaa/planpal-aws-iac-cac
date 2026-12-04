# modules/alb

Internet-facing Application Load Balancer with HTTPS/HTTP listeners and optional path-based routing rules.

DNS is **not** managed here. The module exposes `alb_dns_name` and `alb_zone_id`; the public Route 53 alias record is created in the `global` env from those outputs, so DNS for every environment lives in one place.

## What it creates

| File           | Resource                                  | Purpose                                                      |
|----------------|-------------------------------------------|--------------------------------------------------------------|
| `alb.tf`       | `aws_lb.this`                             | The load balancer itself, internet-facing                    |
| `listeners.tf` | `aws_lb_listener.https` (443)             | HTTPS listener with the ACM cert; default forward to web TG  |
| `listeners.tf` | `aws_lb_listener_rule.this` (count)       | One path-based forward rule per `listener_rules` entry       |
| `listeners.tf` | `aws_lb_listener.http_redirect` (80)      | HTTP -> 301 redirect to HTTPS                                |

## Listener routing

```
:443 HTTPS (ssl_policy ELBSecurityPolicy-TLS13-1-2-2021-06)
  |-- one rule per listener_rules entry (path_patterns -> target_group_arn, at priority)
  \-- default                                            -> web_target_group_arn

:80 HTTP
  \-- default -> 301 redirect to https://<host><path>
```

## Hardening defaults

- `enable_deletion_protection` defaults to `true` to prevent accidental `terraform destroy` of the ALB.
- `drop_invalid_header_fields = true`. `enable_http2` (default `true`) and `idle_timeout` (default `60`) are tunable per caller.
- HTTPS listener pins the TLS 1.3 / 1.2 SSL policy (`ELBSecurityPolicy-TLS13-1-2-2021-06`).
- Port 80 always issues an `HTTP_301` redirect to HTTPS; no plaintext forwarding.
- Access logging to S3 is **off by default** to avoid storage cost. The `dynamic "access_logs"` block keys off `access_logs_bucket` being non-null, and writing only starts once `access_logs_enabled = true`. Because the default is off, `aws_lb.this` carries a scoped `#checkov:skip=CKV_AWS_91` documenting this deliberate cost tradeoff.

## Inputs

| Name                         | Type           | Default       | Description                                                                                   |
|------------------------------|----------------|---------------|-----------------------------------------------------------------------------------------------|
| `name_prefix`                | `string`       | (required)    | Naming prefix for resource names and the `Name` tag. Must be a non-empty string.              |
| `tags`                       | `map(string)`  | `{}`          | Extra tags merged onto taggable resources. Project/Owner/Env come from provider default_tags. |
| `enable_deletion_protection` | `bool`         | `true`        | Prevent accidental `terraform destroy` of the ALB.                                            |
| `idle_timeout`               | `number`       | `60`          | Seconds the ALB keeps an idle connection open before closing it.                              |
| `enable_http2`               | `bool`         | `true`        | Whether the ALB negotiates HTTP/2 on its HTTPS listeners.                                      |
| `alb_security_group_id`      | `string`       | (required)    | Security group attached to the ALB. Public 80/443 ingress.                                    |
| `access_logs_bucket`         | `string`       | `null`        | S3 bucket name for ALB access logs. `null` disables access logging.                           |
| `access_logs_enabled`        | `bool`         | `false`       | Whether access logging is on. Defaults to `false` to avoid S3 cost; set `true` with `access_logs_bucket`. |
| `access_logs_prefix`         | `string`       | `"alb"`       | Key prefix for ALB access logs in the bucket.                                                 |
| `public_subnet_ids`          | `list(string)` | (required)    | Public subnet ids (>= 2, in different AZs) where the ALB nodes live.                           |
| `acm_certificate_arn`        | `string`       | (required)    | Validated ACM certificate ARN to attach to the 443 listener.                                  |
| `web_target_group_arn`       | `string`       | (required)    | Target group ARN for the web client. The HTTPS default action.                                |
| `listener_rules`             | `list(object)` | `[]`          | Path-based forward rules on the HTTPS listener (`name`, `priority`, `target_group_arn`, `path_patterns`). One rule per entry via `count`. |

### `name_prefix` contract

Validation is intentionally generic: any non-empty (after trim) string is accepted. The module derives every resource name from it (`${name_prefix}-alb`, `${name_prefix}-listener-https`, `${name_prefix}-rule-<rule-name>`, `${name_prefix}-listener-http-redirect`). There is no project- or env-specific regex.

## Outputs

| Name                 | Description                                                                                   |
|----------------------|-----------------------------------------------------------------------------------------------|
| `alb_arn`            | ALB ARN. Pass to `modules/waf` for the association.                                           |
| `alb_dns_name`       | ALB's AWS-managed DNS name. Feed into the Route 53 alias record created in the `global` env.   |
| `alb_zone_id`        | ALB hosted-zone id. Feed into the Route 53 alias record created in the `global` env.          |
| `https_listener_arn` | 443 listener ARN. Useful for attaching additional listener rules.                             |

## Tagging

The module sets `Name` and `Component` (`lb`) on every taggable resource (`aws_lb`, both `aws_lb_listener`s, and the `aws_lb_listener_rule`). It does **not** set `Project`, `Owner`, or `Env` — those come from the consumer's provider `default_tags`. Pass any additional tags via the `tags` variable; they are `merge`d on top of the module's `Name`/`Component` map (the `tags` variable wins on key collisions).

## Notes and dependencies

- **DNS lives in the `global` env.** This module does not create Route 53 records. The `global` env reads `alb_dns_name` + `alb_zone_id` (e.g. via a remote-state lookup) and creates the public A/AAAA alias record there, keeping all hosted-zone changes in one stack. Use an A-alias (not a CNAME) so it resolves at the zone apex in a single query.
- **Target groups live elsewhere.** They are defined in `modules/target_groups/`; the ASGs register into them. This module only references the existing TGs by ARN, which avoids a circular dependency between the ALB and the ASGs.
- **Cert validation ordering.** `acm_certificate_arn` should be the validated cert (e.g. the ARN from `aws_acm_certificate_validation` in `modules/acm`). Terraform then waits for validation to finish before the listener attaches it; no `depends_on` is needed.

## Example

```hcl
module "alb" {
  source = "../../modules/alb"

  name_prefix           = "planpal-prod"
  alb_security_group_id = module.security_groups.alb_id
  public_subnet_ids     = module.network.public_subnet_ids

  acm_certificate_arn  = module.acm.certificate_arn
  web_target_group_arn = module.target_groups.web_arn

  listener_rules = [
    {
      name             = "api"
      priority         = 100
      target_group_arn = module.target_groups.api_arn
      path_patterns    = ["/api/*"]
    }
  ]

  tags = {
    CostCenter = "platform"
  }
}
```
