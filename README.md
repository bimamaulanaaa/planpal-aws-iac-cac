# PlanPal on AWS: Infrastructure as Code and Configuration as Code

Terraform, Packer and Ansible for a multi-environment AWS platform: the network, load balancing, compute, data stores and observability stack for a web and backend application, plus the automation that configures and releases it.

## How the pieces fit

```
Packer ──► base / web / backend AMIs (Ansible roles baked in)
                │
Terraform ──► VPC, subnets, ALB + WAF, ASG, EC2, RDS, ElastiCache,
              IAM, Secrets Manager, S3 artifact buckets   (tags: role, env)
                │
Ansible ──► reads Terraform's EC2 tags through the AWS dynamic inventory,
            configures each fleet and rolls out releases
```

Terraform decides what exists and tags it. Ansible never keeps a host list: it discovers hosts from those tags, so the two stay in sync.

## Layout

```
terraform/
  terraform/modules/   network, subnets, alb, waf, ec2, tg_asg, rds,
                       elasticache, iam, secrets, s3, office_hours
  terraform/envs/      staging, production, global (tooling), pager8
  policy/              OPA / Conftest rules
  docs/                account constraints, security groups, ALB health
ansible/
  roles/               backend, web, nats, redis, observability, sonarqube,
                       jenkins, openvpn, telemetry_agent, ai_runner, common
  playbooks/           one entry point per fleet, plus site.yml
  inventories/         dynamic AWS inventory per environment
  packer/              AMI templates and the roles they bake in
```

## What is worth a look

- **Reusable modules with tests**: most modules ship unit and integration suites (`*.tftest.hcl`) and a readme.
- **Per-environment roots**: each environment has its own state and variables and composes the shared modules.
- **Policy as code**: Checkov, tflint, Trivy and OPA/Conftest rules gate the Terraform. gitleaks, yamllint and ansible-lint gate the rest, wired through pre-commit.
- **Safe releases**: artifacts live in versioned S3 buckets. Release tasks run `serial: 1`, flip a `current` symlink, restart the systemd units and health-check before pruning old releases. Rollback means pointing a deploy at an earlier artifact.
- **Secrets stay out of code**: values come from AWS Secrets Manager or SSM at apply or run time, never from committed files.
- **Cost visibility**: Infracost configuration and an Atlantis config for PR-driven plans.
- **Observability**: VictoriaMetrics, Grafana and telemetry agents deployed by Ansible roles.

## Working with it

Terraform 1.10 or newer is required. Replace the placeholder account ID (`123456789012`), bucket names and domains with your own before use.

```bash
cd terraform/terraform/envs/staging
terraform init
terraform plan
```

```bash
cd ansible
pip install -r requirements.txt
ansible-galaxy collection install -r requirements.yml
ansible-playbook -i inventories/stg playbooks/site.yml --check --diff
```

This repository is a sanitized copy. Account IDs, domains, hosts and credentials were replaced or removed, and nothing here has been applied from this copy.

## Credits

Built as a team project during a DevOps bootcamp.
