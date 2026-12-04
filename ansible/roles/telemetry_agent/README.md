# telemetry_agent

Runs on **every host** (`hosts: all`, wired into `playbooks/site.yml` right after `common`). It keeps
`common` a true baseline and puts all telemetry shipping in one place. It installs two agents from
pinned release binaries under hardened systemd units:

- **node_exporter** (`:9100`) — host metrics (CPU, memory, disk, network). Alloy on the local host
  scrapes it.
- **Grafana Alloy** — scrapes local metrics endpoints, remote-writes metrics to VictoriaMetrics, reads
  the systemd journal (`loki.source.journal`), and pushes logs to Loki. Both write paths go through
  nginx on the observability host with mTLS. The `alloy` user is added to the `systemd-journal` group
  so it can read the journal.

Every metric sample and log line is labelled with `host`, `env`, and `role` taken from the instance's
EC2 tags (`tags.Env` / `tags.AnsibleRole`), so Loki queries line up with VictoriaMetrics labels.

## Variables

`defaults/main.yml` pins the node_exporter and Alloy versions + download URLs, the install/data dirs,
the node_exporter listen port, the mTLS secret name, and the shared observability write endpoint. The
`env` / `role` / `host` label values are derived from inventory tags with an `unknown` fallback so the
role still converges under molecule or a bare host.

## Notes

The Alloy config (`config.alloy`) is validated with `alloy fmt` before it is written. Because both
agents download sizeable binaries, this role is listed in the CI `MOLECULE_SKIP_ROLES` set.
