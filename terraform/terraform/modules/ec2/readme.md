# ec2

One or more hardened, encrypted EC2 hosts from a single generic interface. It serves two shapes:

1. **Stateful service** — an instance with a persistent encrypted data EBS volume (e.g. Redis, NATS),
   where the instance is cattle but the data must survive a recreate.
2. **Stateless fleet / generic Docker host** — one or more identical instances (`instance_count`) you
   provision via `user_data` (install Docker, run containers), typically with no data volume (e.g. a
   CI runner, SonarQube, Grafana, Atlantis).

Everything beyond the plain instance is **opt-in**, so the same module is reusable across both without
forcing a data volume where it doesn't apply.

DNS is **not** managed here. The module exposes the AWS-assigned addresses via `private_ips`; any
Route 53 record is created in the `global` env, keeping all hosted-zone changes in one stack.

## What it creates

| Resource | When | Purpose |
|---|---|---|
| `data.aws_ami.this` | `ami_id == null` | Resolves an AMI from `ami_name_filter` / `ami_owners` (default: latest Ubuntu 24.04 LTS, amd64) |
| `aws_instance.this` | always (`count = instance_count`) | The EC2 instance(s): encrypted root EBS, IMDSv2 required, EBS-optimized, monitoring, optional `user_data` |
| `aws_ebs_volume.data` | `data_volume_sizes_gb` non-empty | One persistent gp3 data volume per instance, encrypted, pinned to `availability_zone` |
| `aws_volume_attachment.data` | `data_volume_sizes_gb` non-empty | Attaches each data volume one-to-one to its instance at `data_volume_device_name` (`force_detach = true`) |

## What it does NOT create
- No DNS record — the `global` env creates any record from this module's `private_ips` output.
- No security group — supply one via `security_group_id` (+ optional `additional_security_group_ids`).
- No IAM role / instance profile — supply one via `instance_profile_name` (or leave it `null` to attach no profile; without one the host has no SSM access).
- No load balancer / target group — front the instance(s) with the `alb` / `target_groups` modules if they need ingress.
- No service installation beyond `user_data` — heavier provisioning is Ansible's job (the `AnsibleRole` tag drives dynamic inventory).

## Design notes

### Instance count
`instance_count` (default `1`) controls how many identical instances launch via `count`. Use `> 1` for a
stateless fleet behind a target group. All instances share one `subnet_id` (and `availability_zone` when
data volumes are used).

### Optional data volumes
`data_volume_sizes_gb` defaults to `[]` — a bare instance with no extra volume. Pass one size per
instance (e.g. `[16]` for a single host, `[16, 32]` for a two-host fleet with different disks) to create
and attach a persistent gp3 volume per instance. Its length must equal `instance_count`, and
`availability_zone` must be set (EBS is AZ-scoped). `data_volume_device_name` (default `/dev/sdf`)
controls where each attaches. The volumes survive instance recreation; Ansible/`user_data` mounts them.

### user_data
Pass a cloud-init/shell script via `user_data` to bootstrap the host(s) (e.g. install Docker and run a
container). When null, the module writes a minimal boot-log placeholder and leaves real provisioning to
Ansible. Changing `user_data` replaces the instance(s) — for long-lived state, keep it on the separate
data volume.

### Encryption & access
Root and data volumes are encrypted; pass a CMK via `kms_key_arn` (null falls back to the AWS-managed EBS
key). IMDSv2 is required. Reach the host over SSM (no SSH/key needed) when an `instance_profile_name` is supplied; omit it for a host that needs no role.
`associate_public_ip_address` defaults to the subnet's behavior — set it `true` only for a deliberately
public-subnet host.

### Recovery (stateful mode)
If an instance is lost, taint it and apply: the data volume detaches (`force_detach = true`), a new
instance launches (with a fresh AWS-assigned private IP), the volume reattaches, and Ansible re-installs
the service and remounts the data path. Data on the separate EBS volume is preserved.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `name_prefix` | `string` | — (required) | Naming prefix for resource names and the `Name` tag. Validated non-empty only. |
| `service_name` | `string` | — (required) | Short service name used in Name tags and the default boot-log. Lowercase + hyphens (e.g. `redis`, `atlantis`). |
| `component` | `string` | — (required) | Value for the `Component` tag (e.g. `cache`, `broker`, `ci`, `observability`). |
| `ansible_role` | `string` | — (required) | Value for the `AnsibleRole` tag; Ansible groups hosts by it. |
| `instance_count` | `number` | `1` | Number of identical instances to launch via `count`. Use `> 1` for a stateless fleet. |
| `subnet_id` | `string` | — (required) | Subnet to launch in. Must be in `availability_zone` when a data volume is created. |
| `availability_zone` | `string` | `null` | AZ for the data EBS volumes. Required only when `data_volume_sizes_gb` is non-empty. |
| `security_group_id` | `string` | — (required) | Primary SG attached to the instance(s). |
| `additional_security_group_ids` | `list(string)` | `[]` | Extra SGs attached alongside the primary. |
| `associate_public_ip_address` | `bool` | `null` | Assign a public IP. `null` uses the subnet default; set `true` only for a public-subnet host. |
| `instance_profile_name` | `string` | `null` | IAM instance profile name (SSM access + service-specific perms). `null` attaches no profile. |
| `ami_id` | `string` | `null` | Explicit AMI id. When `null`, resolved from `ami_name_filter` / `ami_owners`. |
| `ami_name_filter` | `string` | `null` | AMI filter when `ami_id` is null. `null` derives the Ubuntu 24.04 LTS filter from `ami_architecture`. |
| `ami_architecture` | `string` | `"amd64"` | Arch for the derived Ubuntu filter (`amd64` or `arm64`). |
| `ami_owners` | `list(string)` | `["099720109477"]` | AMI owner ids for the lookup. Default: Canonical. |
| `instance_type` | `string` | `"t3.small"` | EC2 instance type. |
| `detailed_monitoring` | `bool` | `true` | EC2 detailed (1-min) monitoring. Set `false` on low-priority tooling hosts to save cost. |
| `user_data` | `string` | `null` | Cloud-init/shell bootstrap. `null` uses a minimal boot-log placeholder. |
| `root_volume_size_gb` | `number` | `8` | Root EBS size in GB (OS + container images). |
| `data_volume_sizes_gb` | `list(number)` | `[]` | One persistent gp3 data volume per entry, sized per entry (GB), one per instance. `[]` creates none; a non-empty list's length must equal `instance_count`. |
| `data_volume_device_name` | `string` | `"/dev/sdf"` | Device name for each data volume when `data_volume_sizes_gb` is non-empty. |
| `kms_key_arn` | `string` | `null` | CMK ARN for root + data EBS encryption. `null` uses the AWS-managed EBS key. |
| `tags` | `map(string)` | `{}` | Extra tags merged onto taggable resources. `Project`/`Owner`/`Env` come from provider `default_tags`. |

> AMI: defaults to the latest Ubuntu 24.04 LTS from Canonical (ships the SSM agent); set `ami_id` to pin an image, or `ami_name_filter`/`ami_owners` for a different OS/architecture — the module is OS-agnostic.

## Outputs

| Name | Description |
|---|---|
| `instance_ids` | EC2 instance ids, one per `instance_count` (e.g. for `aws ssm start-session --target <id>`). |
| `private_ips` | AWS-assigned private IPs, one per instance. The global env can point DNS records at these. |
| `public_ips` | Public IPs where one was assigned, one per instance (null entries where none). |
| `data_volume_ids` | Data EBS volume ids, one per instance, or an empty list when no data volumes were created. |
| `ami_id` | AMI id the instances use (pinned via `lifecycle.ignore_changes`). |
| `ami_name_filter` | Effective AMI name filter used for the lookup. |

## Tagging

The module sets only resource-identity tags: `Name` and `Component` on every taggable resource, plus
`AnsibleRole` on the instance. The `Name` tag carries the `count` index (e.g. `…-ec2-redis-0`,
`…-ebs-redis-data-0`) so a fleet's instances and volumes stay distinguishable. `Project`/`Owner`/`Env`
are intentionally **not** set here — they come from the consumer's provider `default_tags`. Extra `tags`
are `merge`d onto every taggable resource (instance, root block device, data volume).

> `aws_volume_attachment` is not taggable, so it carries no tags.

## Examples

### Stateful service (single host + data volume)

```hcl
module "redis" {
  source = "../../modules/ec2"

  name_prefix  = "planpal-prod"
  service_name = "redis"
  component    = "cache"
  ansible_role = "redis"

  subnet_id         = module.network.private_subnets["a"].id
  availability_zone = module.network.private_subnets["a"].availability_zone

  security_group_id     = module.security_groups.redis_id
  instance_profile_name = module.iam.redis_instance_profile_name

  instance_type        = "t3.small"
  data_volume_sizes_gb = [16]
  kms_key_arn          = module.kms.key_arn
}
```

### Stateless fleet / Docker host (no data volume, ALB-fronted)

```hcl
module "atlantis" {
  source = "../../modules/ec2"

  name_prefix  = "tooling"
  service_name = "atlantis"
  component    = "ci"
  ansible_role = "atlantis"

  instance_count        = 2
  subnet_id             = module.network.private_subnets["a"].id
  security_group_id     = module.tooling_sgs.atlantis_id
  instance_profile_name = module.tooling_iam.atlantis_instance_profile_name

  instance_type       = "t3.small"
  detailed_monitoring = false
  kms_key_arn         = module.kms.key_arn

  user_data = <<-EOT
    #!/usr/bin/env bash
    set -euo pipefail
    apt-get update -y && apt-get install -y docker.io
    systemctl enable --now docker
    docker run -d --restart=always -p 4141:4141 \
      -e ATLANTIS_GH_HOSTNAME=... runatlantis/atlantis:latest
  EOT
}
```
