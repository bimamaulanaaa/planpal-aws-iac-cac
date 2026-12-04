# subnets

Reusable Terraform module that **carves per-environment subnets** into a shared VPC. The VPC, IGW, and NAT live in `envs/global/` and are consumed via `terraform_remote_state` outputs. Each env (production, staging, dev) calls this module once with its own CIDR carve-out.

## What this module creates

For a 2-AZ env with both public + private subnets, this is ~12 resources:

| Resource                         | Count | Notes                                                                 |
|----------------------------------|-------|-----------------------------------------------------------------------|
| `aws_subnet.public`              | N     | One per entry in `public_subnets` map                                 |
| `aws_subnet.private`             | M     | One per entry in `private_subnets` map                                |
| `aws_route_table.public`         | 1     | Default route `0.0.0.0/0` → IGW                                       |
| `aws_route_table.private`        | 1     | Default route `0.0.0.0/0` → NAT                                       |
| `aws_route_table_association.public`  | N | Associate each public subnet with the public RT                        |
| `aws_route_table_association.private` | M | Associate each private subnet with the private RT                     |
| `aws_vpc_endpoint.s3`            | 0 or 1 | Optional gateway endpoint on the private RT. Default on.              |

Total = `2 + 2*N + 2*M + (1 if s3_endpoint_enabled else 0)`. For 2 public + 2 private + S3 endpoint = 11 resources.

## When to use

- You have a **shared VPC + NAT + IGW** in a "global" or "shared" env, and you want each app env (prod, staging, dev) to carve its own subnets out of it.
- You want **consistent route table + S3 endpoint wiring** across envs without copy-pasting the same 70+ lines into each env's `.tf` file.

## When NOT to use

- You want the VPC + IGW + NAT created here too — that's a different module (in this repo, `modules/network` handles VPC creation in `envs/global/`).
- All envs share the SAME subnets — then put the subnets in `envs/global/` once and read via remote state (no module needed).

## Inputs

| Variable | Type | Required | Description |
|----------|------|----------|-------------|
| `name_prefix` | `string` | yes | Prefix for resource names + Name tags (e.g. `planpal-prd`). Validated against `^[a-z][a-z0-9-]{1,30}[a-z0-9]$`. |
| `tags` | `map(string)` | no | Merged onto every resource on top of the module's `Component = "network"` default. |
| `vpc` | `object` | yes | `{ id, internet_gateway_id, nat_gateway_id }` — three IDs from global env, all validated by regex. |
| `public_subnets` | `map(object)` | yes | Map keyed by short AZ name. Each value: `{ cidr, az, az_suffix }`. At least 1 required. |
| `private_subnets` | `map(object)` | yes | Same shape as `public_subnets`. At least 1 required. |
| `map_public_ip_on_launch` | `bool` | no | Default `false`. Public subnets don't auto-assign public IPs (ALB doesn't need it). |
| `s3_endpoint_enabled` | `bool` | no | Default `true`. Free gateway endpoint that saves NAT data charges for S3 traffic. |

The `vpc` object has 3 validation blocks (one per ID) that fail-fast if the IDs don't match the expected prefix (`vpc-`, `igw-`, `nat-`).

## Outputs

| Output                    | Type            | Description                                                                                |
|---------------------------|-----------------|--------------------------------------------------------------------------------------------|
| `public_subnet_ids`       | `map(string)`   | Short-AZ-key → subnet id. Use `values(...)` to flatten for resources expecting a list.     |
| `private_subnet_ids`      | `map(string)`   | Same shape for private subnets.                                                            |
| `public_subnets`          | `map(object)`   | Full subnet objects (id + cidr_block + availability_zone) for callers that need them.      |
| `private_subnets`         | `map(object)`   | Same for private.                                                                          |
| `public_route_table_id`   | `string`        | For downstream resources that need to attach to the public RT (e.g. extra route entries).  |
| `private_route_table_id`  | `string`        | Same for private RT.                                                                       |
| `s3_vpc_endpoint_id`      | `string`/`null` | Endpoint id when enabled; `null` when disabled.                                            |

## Example — typical production env

`envs/production/network.tf`:

```hcl
module "subnets" {
  source = "../../modules/subnets"

  name_prefix = local.name_prefix    # "planpal-prd"
  tags        = local.tags

  vpc = {
    id                  = data.terraform_remote_state.global.outputs.vpc_id
    internet_gateway_id = data.terraform_remote_state.global.outputs.internet_gateway_id
    nat_gateway_id      = data.terraform_remote_state.global.outputs.nat_gateway_id
  }

  public_subnets  = var.public_subnets
  private_subnets = var.private_subnets
}
```

`envs/production/terraform.tfvars`:

```hcl
# Production carve-out: 10.8.10.0/24 inside the global VPC (10.8.0.0/16).
# /27 public + /26 private fits cleanly into a /24.
public_subnets = {
  a = { cidr = "10.8.10.0/27",  az = "ap-southeast-3a", az_suffix = "3a" }
  b = { cidr = "10.8.10.32/27", az = "ap-southeast-3b", az_suffix = "3b" }
}

private_subnets = {
  a = { cidr = "10.8.10.64/26",  az = "ap-southeast-3a", az_suffix = "3a" }
  b = { cidr = "10.8.10.128/26", az = "ap-southeast-3b", az_suffix = "3b" }
}
```

## Example — staging env

Same module call, different CIDR carve-out:

```hcl
# envs/staging/terraform.tfvars (when you fill it in)
public_subnets = {
  a = { cidr = "10.8.20.0/27", az = "ap-southeast-3a", az_suffix = "3a" }
}
private_subnets = {
  a = { cidr = "10.8.20.64/26", az = "ap-southeast-3a", az_suffix = "3a" }
}
```

Staging uses `10.8.20.0/24` instead of `10.8.10.0/24`. Same `module "subnets"` call — only the CIDR values + name_prefix differ.

## Example — disable the S3 endpoint (rare)

```hcl
module "subnets" {
  source = "../../modules/subnets"

  # ... other args ...

  s3_endpoint_enabled = false
}
```

S3 gateway endpoints are **free** and they save NAT data charges (S3 calls go direct from private subnet via the endpoint instead of through NAT). Default is `true` for a reason — disable only if you're trying to test what NAT data costs look like.

## Consuming the outputs

Subnets module outputs are MAPS keyed by short AZ name (`"a"`, `"b"`). Different consumers need different shapes:

```hcl
# Pass to RDS subnet group (wants list of strings)
db_subnet_group_name {
  subnet_ids = values(module.subnets.private_subnet_ids)
}

# Pass to ASG (wants list of strings)
vpc_zone_identifier = values(module.subnets.private_subnet_ids)

# Pick a specific AZ for a singleton (Redis pinned to AZ "a")
subnet_id = module.subnets.private_subnet_ids["a"]

# Need the AZ name too (for an AZ-scoped EBS volume)
availability_zone = module.subnets.private_subnets["a"].availability_zone
```

## CIDR sizing guidance

Inside a `/24` carve-out, two clean layouts:

### Option A — /27 public + /26 private (recommended for app envs)
```
public  /27 = 30 usable IPs per subnet  (ALB needs ≥ 8 free for scaling)
private /26 = 62 usable IPs per subnet  (room for fleet growth)
```

```hcl
public_subnets = {
  a = { cidr = "10.8.10.0/27",  az = "ap-southeast-3a", az_suffix = "3a" }
  b = { cidr = "10.8.10.32/27", az = "ap-southeast-3b", az_suffix = "3b" }
}
private_subnets = {
  a = { cidr = "10.8.10.64/26",  az = "ap-southeast-3a", az_suffix = "3a" }
  b = { cidr = "10.8.10.128/26", az = "ap-southeast-3b", az_suffix = "3b" }
}
```

Address space used: `0..63` (public) + `64..191` (private) = leaves `192..255` reserved for future use.

### Option B — /26 public + /26 private (only if you put EC2 in public)
Avoid unless you have a specific reason — putting EC2 in public subnets is rare. Stick with Option A.

### CIDR alignment rules (gotcha)

CIDR blocks MUST align to their prefix-length boundary, or AWS rejects them with `InvalidParameterValue`:

| Prefix | Boundary |
|--------|----------|
| `/27` | every 32 IPs (`.0`, `.32`, `.64`, `.96`, ...) |
| `/26` | every 64 IPs (`.0`, `.64`, `.128`, `.192`) |
| `/25` | every 128 IPs (`.0`, `.128`) |
| `/24` | every 256 IPs (`.0`) |

Example INVALID layouts that AWS rejects:
```
10.8.10.32/26   ← .32 is NOT a /26 boundary; must be .0, .64, .128, or .192
10.8.10.16/27   ← .16 is NOT a /27 boundary; must be .0, .32, .64, ...
```

If you're unsure, use a CIDR calculator or `terraform console` with `cidrsubnet()`.

## Design notes

- **`map_public_ip_on_launch = false` by default** — we don't put EC2 in public subnets (only the ALB lives there, and ALB nodes get their IPs from AWS separately). Set `true` only if you have a specific reason.
- **Component tag** defaults to `"network"`. Override via `var.tags` if needed.
- **`Tier` tag** added by the module: `"public"` on public subnets, `"private"` on private. Useful for cost allocation / IAM conditions.
- **S3 endpoint is Gateway type** (free) — not Interface type ($7/mo). Gateway endpoints attach to a route table; Interface endpoints attach to subnets via ENIs.
- **Data sources used:** `data.aws_region.current` only — for the S3 endpoint's `service_name`. No data lookups for VPC/IGW/NAT (you pass IDs in, and the module trusts them).

## Requirements

| Provider     | Version  |
|--------------|----------|
| Terraform    | `>= 1.10` (needs `optional()` defaults — available since 1.3) |
| AWS provider | `~> 6.0` |

## Files

| File           | Purpose                                                  |
|----------------|----------------------------------------------------------|
| `main.tf`      | Subnets + route tables + associations + S3 endpoint      |
| `variables.tf` | 7 input variables, all with regex validation             |
| `outputs.tf`   | Subnet id maps + full subnet objects + RT ids + endpoint id |
| `versions.tf`  | Terraform + provider version constraints                 |
| `tests/`       | 25 unit tests covering creation, routing, S3 endpoint toggle, tag merging, AZ scaling (1-3 AZs), and input validation |
