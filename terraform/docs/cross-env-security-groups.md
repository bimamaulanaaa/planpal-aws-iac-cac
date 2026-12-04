# Cross-env security-group rules (pager8 → production RDS)

Pager8 runs in its own env root (`terraform/envs/pager8`) but shares the **production RDS
instance** — its "dedicated database" is a separate logical database on that same instance
(`terraform/envs/pager8/secrets.tf` builds `pager8_database_url` from the production remote
state's `rds_endpoint`). So the Pager8 backend must reach the production RDS SG on 5432.

## How the rule is owned

The pager8 env owns that ingress rule, out-of-stack from production:

- `terraform/envs/pager8/security_groups.tf` → `aws_vpc_security_group_ingress_rule`
  `rds_from_pager8`, targeting `data.terraform_remote_state.production.outputs.rds_security_group_id`
  and referencing the pager8 API SG.
- `terraform/envs/production/outputs.tf` publishes `rds_security_group_id` for exactly this.

This is deliberate: production applies before pager8 exists on a clean rebuild, so production
cannot reference the pager8 SG directly.

## Why production's RDS SG ignores `ingress`

`aws_security_group.rds` (production) declares its own rule (Postgres from the backend SG) with an
**inline `ingress` block**, which is *authoritative* — Terraform reconciles the live SG to exactly
the inline set and would **revoke any rule it doesn't declare**, including the pager8 rule added
out-of-stack. That made every production apply a latent outage for pager8's DB access.

The fix is `lifecycle { ignore_changes = [ingress] }` on `aws_security_group.rds`: production still
creates the SG and its initial backend rule, but never touches ingress afterwards, so the pager8
env's rule survives. To change production's own RDS ingress later, edit the block and temporarily
drop the `ignore_changes` (or migrate both rules to standalone `aws_vpc_security_group_ingress_rule`
resources so nothing is authoritative).
