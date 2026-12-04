# observability

Stands up the self-hosted Grafana observability stack on the single shared **observability host** in
the `global` environment: VictoriaMetrics (metrics), Loki (logs), Tempo (traces) and Grafana
(dashboards + Unified Alerting). Grafana routes firing alerts to **pager8**, which turns a
`critical`/`warning` alert into a phone call.

This role mirrors the `sonarqube` role for the binary-install + nginx-TLS pattern and the `nats`/`redis`
roles for the `tasks/<concern>.yml` split. It depends on `common` (baseline packages + AWS CLI v2).

## What it installs

Each component is a downloaded release binary run under a hardened systemd unit that logs to journald.
Binaries live in a versioned `/opt/<component>-<version>` directory with a stable `/opt/<component>`
symlink, so upgrades are a version bump.

The Terraform-attached data EBS volume is formatted and mounted at `/var/lib/observability`.
VictoriaMetrics, Loki, Tempo and Grafana store their data below that mount.

| Component | Bind | Purpose |
|---|---|---|
| VictoriaMetrics | `127.0.0.1:8428` | stores metrics pushed by Alloy remote write |
| Loki | `127.0.0.1:3100` | stores journald logs pushed by Alloy |
| Tempo | `0.0.0.0:4317` (OTLP gRPC), `0.0.0.0:4318` (OTLP HTTP) | receives traces |
| Grafana | `127.0.0.1:3000` | dashboards + alerting, reached only through nginx TLS |
| nginx | `0.0.0.0:443`, `0.0.0.0:8443` | TLS for Grafana and mTLS for Alloy writes |

VictoriaMetrics, Loki and Grafana are bound to loopback. Grafana is reachable only through the nginx
TLS vhost on `443`. Alloy writes metrics and logs through the nginx mTLS vhost on `8443`, which proxies
`/metrics/...` to VictoriaMetrics and `/loki/...` to Loki. Tempo listens on `4317`/`4318` because the
backend and web apps push OTLP traces directly over the shared VPC.

## Why Alloy remote write

The backend and web tiers run as Auto Scaling Groups, so their private IPs churn. Rather than make the
observability host discover and scrape every target, each host runs `telemetry_agent`. Alloy scrapes
local exporters and app metrics on `127.0.0.1`, labels the samples from EC2 inventory tags, and pushes
them to VictoriaMetrics with mTLS. That keeps app security groups closed for metrics ports and avoids
an EC2 service-discovery IAM grant on the observability host.

## Local scrape jobs and the port matrix

| Job | Port | Source |
|---|---|---|
| `node` (all hosts) | 9100 | node_exporter (telemetry_agent role) |
| `backend` | 9090 | `planpal-server` `/metrics` |
| `backend-schedule` / `backend-notification` / `backend-ai` | 9091 / 9092 / 9093 | per-worker `/metrics` |
| `redis` | 9121 | redis_exporter (redis role) |
| `nats` | 7777 | prometheus-nats-exporter (nats role) |
| `web` | 9100 | node_exporter (web has no app `/metrics`) |

All of those ports are local to their host from the network perspective. The matching security-group
rules are owned by Terraform: the observability SG allows VPC CIDR ingress on `8443`, `4317`, and
`4318`, and Grafana UI on `443` from the OpenVPN server security group.

## Grafana provisioning and secrets

`provisioning.yml`, `grafana.yml`, and `nginx.yml` fetch secrets **on the host** with the AWS CLI (the instance
profile grants read on `planpal-observability-*` and `planpal-grafana-*`), register them with `no_log: true`,
`changed_when: false`, `check_mode: false`, into `no_log` facts, and template them into `0640 grafana`
files. The rendered `contact-points.yaml` holds the ingest secret and is never committed — it is
produced only on the host (and defensively gitignored).

- `planpal-grafana-admin-credentials` → Grafana admin password (`grafana.env`). `SecretString`
  shape: JSON `{"admin_user": "admin", "admin_password": "<value>"}` (the role reads `admin_password`).
- `planpal-observability-pager8-ingest` → the pager8 webhook credential. `SecretString` is the
  **raw token string** (not JSON); the role uses it verbatim as the `Authorization: Bearer` credential.
- `planpal-observability-mtls` → the mTLS bundle for nginx and Alloy. `SecretString` shape:
  JSON with `ca_cert`, `server_cert`, `server_key`, `client_cert`, and `client_key`.

These shapes match what the Terraform layer writes (`envs/global/tooling_secrets.tf`). Coordinate the
pager8 raw-token value with the `*-secret-pager8-backend` `ingest_shared_secret` value.

File-provider datasources (`datasources.yaml`) wire VictoriaMetrics, Loki and Tempo with traces↔logs
correlation: the Loki datasource carries a `derivedFields` entry that turns a log's `trace_id` into a
link to the Tempo trace, and the Tempo datasource carries `tracesToLogsV2` back to Loki.

## The pager8 Bearer nuance (load-bearing)

The webhook receiver sets `authorization_scheme: Bearer` and puts the **raw** secret in
`secureSettings.authorization_credentials`. Grafana then sends `Authorization: Bearer <raw>`.
Pager8 stores `INGEST_SHARED_SECRET` as the raw token and accepts the Bearer header form.
**Do not prepend `Bearer ` to the value here** — Grafana adds the scheme.

## Alerting

`notification-policies.yaml` keeps the default receiver for `info` and routes only
`severity =~ "critical|warning"` to `pager8-webhook`, grouped by `[alertname, service]` with
`group_wait 30s`, `group_interval 5m`, `repeat_interval 4h`.

`alert-rules.yaml` provisions Grafana-managed rules (backend error-rate / p99 / DB-pool / worker;
host node-down / disk / CPU / memory; NATS and Redis down), each carrying `labels.severity`,
`labels.service`, and `summary` / `description` / `runbook_url` annotations. The rule list lives in
`defaults/main.yml` as `observability_alert_rules` and is rendered by a single loop.

## Variables

Tunables live in `defaults/main.yml` (pinned versions, download URLs, install/data dirs, ports,
retention, `observability_alert_rules`, secret **names**, pager8 URL, nginx server name). Per-environment / authoritative values for the shared host are set in
`inventories/global/group_vars/role_observability.yml`. Defaults hold no secret values.

## Deploy

```bash
ansible-playbook -i inventories/global/aws_ec2.yml playbooks/observability.yml --check --diff
ansible-playbook -i inventories/global/aws_ec2.yml playbooks/observability.yml
```

Deploy is the owner's manual pipeline call; the CI `deploy-observability` step targets
`playbooks/observability.yml`.
