# office_hours

Stops a set of EC2 instances every evening and starts them every morning to cut
idle cost outside working hours. Uses two EventBridge Scheduler schedules and one
scoped IAM role (start/stop limited to the given instance ARNs).

Not for Auto Scaling Groups — schedule those with `aws_autoscaling_schedule`
directly (setting desired/min/max to 0 off-hours).

| Input | Description |
|-------|-------------|
| `name_prefix` | Prefix for the role, policy, and schedule names. |
| `region` | Region the instances live in (used to build their ARNs). |
| `instance_ids` | Instance ids to stop/start (at least one). |
| `permissions_boundary_arn` | Boundary attached to the scheduler role. |
| `timezone` | IANA tz for the cron expressions (default `Asia/Jakarta`). |
| `start_expression` / `stop_expression` | EventBridge cron (default 08:00 / 18:00 daily). |
