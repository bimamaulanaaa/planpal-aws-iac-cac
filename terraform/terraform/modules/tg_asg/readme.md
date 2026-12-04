# tg_asg

Reusable Terraform module that creates a **Target Group + Launch Template + AutoScaling Group** with optional listener-rule and target-tracking autoscaling.

Designed to be project- and environment-agnostic — the caller supplies all identity (name_prefix), networking, IAM, and AMI inputs. The module owns only the TG/LT/ASG lifecycle.

## What this module creates

| Resource                  | Always? | Notes                                                              |
|---------------------------|---------|--------------------------------------------------------------------|
| `aws_launch_template`     | yes     | The instance "blueprint" the ASG launches from                     |
| `aws_autoscaling_group`   | yes     | Sizing, replacement strategy, instance-refresh                     |
| `aws_lb_target_group`     | opt-in  | Default on (`target_group.enabled = true`); off for ASG-only fleets |
| `aws_lb_listener_rule`    | opt-in  | Default OFF; turn on only if the ALB module does NOT own rules     |
| `aws_autoscaling_policy`  | opt-in  | Default OFF; target-tracking scaling                               |

## When to use this module

- **Stateless app fleets** that scale horizontally behind an ALB (web servers, API servers, background workers).
- **Multi-AZ HA** is required — the ASG spreads instances across the subnets you give it.
- **Instance refresh** when AMI / user-data changes — rolling replacement happens automatically.

## When NOT to use this module

- **Singleton stateful services** (Redis, NATS, Atlantis, bastion). Use `modules/ec2` instead — it provisions a pinned `aws_instance` with a static private IP and persistent EBS data volume.
- **Pinned-IP needs** — ASG instances have ephemeral IPs.
- **Persistent local disk** — root volume is `delete_on_termination = true`; data lives in RDS/Redis/S3.

For the rationale and a side-by-side comparison with `modules/ec2`, see `docs/MODULE-GUIDELINES.md`.

## Inputs

The module uses **bundled object variables** so the call site stays readable. All complex inputs default to `{}` and use `optional()` fields with sensible defaults — pass only what you need to override.

| Variable          | Type            | Required? | Description                                                                                 |
|-------------------|-----------------|-----------|---------------------------------------------------------------------------------------------|
| `name_prefix`     | `string`        | yes       | Naming prefix (e.g. `planpal-prd-backend`). Lowercase + hyphens, 3-32 chars.                |
| `tags`            | `map(string)`   | no        | Tags merged onto every resource (overrides module defaults on key collision).               |
| `network`         | `object`        | yes       | `vpc_id`, `private_subnet_ids` (list), `security_group_ids` (list).                         |
| `instance_config` | `object`        | yes       | `ami_id` required. Other fields optional (instance_type, IAM profile, user_data, disk, IMDS).|
| `asg_config`      | `object`        | no        | Sizing + replacement strategy. All fields optional.                                         |
| `target_group`    | `object`        | no        | Port, health-check settings, stickiness. Set `enabled = false` to skip the TG.              |
| `listener_rule`   | `object`        | no        | Default `enabled = false`. Turn on if this module should own its ALB listener rule.         |
| `scaling_policy`  | `object`        | no        | Default `enabled = false`. Target-tracking on cpu / network_in / network_out / alb_request_count. |

See `variables.tf` for the full nested-field reference.

## Outputs

| Output                          | Description                                                            |
|---------------------------------|------------------------------------------------------------------------|
| `asg_name`, `asg_id`, `asg_arn` | AutoScaling Group identifiers                                          |
| `launch_template_id`            | Launch template id (use with `version`)                                |
| `launch_template_latest_version`| Latest LT version number                                               |
| `target_group_arn`              | Target Group ARN — **feed this into your alb module**. `null` when disabled. |
| `target_group_arn_suffix`       | TG ARN suffix (needed for `ALBRequestCountPerTarget` metrics)          |
| `target_group_name`             | TG name                                                                |
| `listener_rule_arn`             | Only set when `listener_rule.enabled = true`                           |
| `scaling_policy_arn`            | Only set when `scaling_policy.enabled = true`                          |

## Example — minimal (stateless backend behind your alb module)

```hcl
module "backend" {
  source = "../../modules/tg_asg"

  name_prefix = "planpal-prd-backend"
  tags        = local.tags

  network = {
    vpc_id             = module.network.vpc_id
    private_subnet_ids = values(module.network.private_subnet_ids)
    security_group_ids = [module.security_groups.backend_id]
  }

  instance_config = {
    ami_id                = data.aws_ami.ubuntu.id
    instance_type         = "t3.small"
    instance_profile_name = module.iam.instance_profile_names["backend"]
    user_data             = file("${path.module}/userdata/backend.sh")
  }

  target_group = {
    port              = 8080
    health_check_path = "/health"
  }

  asg_config = {
    min_size          = 2
    max_size          = 4
    desired_capacity  = 2
    health_check_type = "ELB"   # use TG health, not just EC2 status
  }
}

# Wire the TG into the shared alb module:
module "alb" {
  source = "../../modules/alb"
  # ...
  api_target_group_arn = module.backend.target_group_arn
  web_target_group_arn = module.web.target_group_arn
}
```

## Example — with CPU-based autoscaling

```hcl
module "backend" {
  source = "../../modules/tg_asg"
  # ... (network, instance_config, target_group, asg_config as above) ...

  scaling_policy = {
    enabled      = true
    metric       = "cpu"
    target_value = 65       # keep average CPU near 65%
  }
}
```

## Example — module owns its own ALB listener rule

For projects where the ALB module does NOT create rules itself.

```hcl
module "backend" {
  source = "../../modules/tg_asg"
  # ... (network, instance_config, target_group, asg_config as above) ...

  listener_rule = {
    enabled       = true
    listener_arn  = module.alb.https_listener_arn
    priority      = 100
    path_patterns = ["/api/*"]
  }
}
```

## Example — ASG without a load balancer (e.g. queue workers)

```hcl
module "worker" {
  source = "../../modules/tg_asg"
  # ... (network, instance_config as above) ...

  target_group = {
    enabled = false       # no TG, ASG runs free
  }

  asg_config = {
    min_size         = 1
    max_size         = 10
    desired_capacity = 2
    health_check_type = "EC2"     # no TG → must use EC2 health
  }

  scaling_policy = {
    enabled      = true
    metric       = "cpu"
    target_value = 70
  }
}
```

## Integration with this repo's `modules/alb`

This repo's `modules/alb` **owns the listener and listener rules** — it takes TG ARNs as inputs (`api_target_group_arn`, `web_target_group_arn`) and creates the routing itself. So with this alb module:

- Leave `listener_rule.enabled = false` (the default).
- Output `target_group_arn` from each tg_asg call and pass it into the alb module.

For other projects where the ALB module does NOT own routing rules, set `listener_rule.enabled = true` and pass `listener_arn` + path/host patterns to this module.

## Per-env override pattern

Same module call, different `.tfvars` per environment:

```hcl
# staging.tfvars
backend_config = {
  instance_type    = "t3.micro"
  min_size         = 1
  max_size         = 2
  desired_capacity = 1
}

# production.tfvars
backend_config = {
  instance_type    = "t3.small"
  min_size         = 2
  max_size         = 6
  desired_capacity = 2
}
```

Then in the root `main.tf`:

```hcl
variable "backend_config" {
  type = object({
    instance_type    = string
    min_size         = number
    max_size         = number
    desired_capacity = number
  })
}

module "backend" {
  source = "../../modules/tg_asg"
  # ...
  instance_config = { ami_id = data.aws_ami.ubuntu.id, instance_type = var.backend_config.instance_type, ... }
  asg_config      = { min_size = var.backend_config.min_size, max_size = var.backend_config.max_size, ... }
}
```

## Design notes

- **`name_prefix` regex** is generic: `^[a-z][a-z0-9-]{1,30}[a-z0-9]$`. No project-specific lock-in.
- **`Component` tag** defaults: `compute` (instances/LT/ASG), `lb-target` (TG), `lb` (listener rule). Caller can override via `tags`.
- **`ignore_changes = [desired_capacity]`** — Terraform won't fight a running autoscaler. To lock the size, set `min_size = max_size = desired_capacity`.
- **`instance_refresh.triggers = ["launch_template"]`** — ASG rolls instances automatically when the LT changes (AMI, user-data, etc.).
- **IMDSv2 only by default** — `metadata_http_tokens = "required"`. Caller can opt out via `instance_config`.
- **`create_before_destroy` on LT + TG + ASG** — replacements happen safely without downtime.
- **`health_check_type = "ELB"`** is strongly recommended when a TG is attached — without it, ASG only watches EC2 lifecycle, not application health.

## Requirements

| Provider | Version |
|----------|---------|
| Terraform | `>= 1.10` (needs `optional()` with default values, available since 1.3) |
| AWS provider | `~> 6.0` |

## Files

| File           | Purpose                                                                |
|----------------|------------------------------------------------------------------------|
| `main.tf`      | Resources (LT + TG + ASG + optional listener rule + scaling policy)    |
| `variables.tf` | 7 typed input variables (bundled objects)                              |
| `outputs.tf`   | ASG, LT, TG, listener-rule, scaling-policy identifiers                 |
| `versions.tf`  | Terraform + provider version constraints                               |
| `tests/`       | Native Terraform tests                                                 |
