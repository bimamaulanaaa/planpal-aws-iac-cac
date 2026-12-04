# nginx, the ALB, and instance health checks

## nginx is not the load balancer

The AWS ALB is. Its target groups point **directly at the app port** (`backend_port`,
`web_port`) and it does path routing (`/api/*` -> backend, `/` -> web). nginx plays two other,
unrelated roles:

- **App hosts (`backend`, `web`, `pager8_backend`): a bootstrap placeholder.** The launch-template
  user-data (`terraform/envs/{staging,production}/tg_asg.tf`) installs nginx to listen on the app
  port. The Ansible deploy then **stops + removes it** (`roles/{backend,web,pager8_backend}/tasks/main.yml`)
  and the real app takes the port. nginx never proxies the app.
- **Tooling hosts (`jenkins`, `sonarqube`, `grafana`): a real TLS/mTLS reverse proxy.** These are
  single private instances with **no ALB** in front, reached over the VPN. nginx terminates HTTPS
  (`:443`, grafana also `:8443` mTLS for Alloy). **This nginx is required** — do not remove it.

## The mock-503 + EC2-health-check change (this PR)

Previously the bootstrap mock returned **200** on the ALB health path, so a fresh (not-yet-deployed)
or failed-deploy host looked **healthy** to the ALB and received real user traffic — serving the
placeholder. (This bit production when a deploy was interrupted.)

Fix: the mock now returns **503** on the health path, so such a host is ALB-**unhealthy** and gets no
traffic. But with `health_check_type = ELB` the ASG would then terminate every new instance after the
grace window (deploys are Jenkins-triggered, not on launch -> thrash). So the ASG is switched to
**`health_check_type = EC2`**: the instance survives on EC2 status while the ALB withholds traffic
until the real app is up. App-process crashes are covered by the systemd unit's `Restart=on-failure`.

**Tradeoff:** the ASG no longer auto-*replaces* an instance whose app is persistently down (systemd
restart + a re-deploy cover it). Watch for hosts sitting ALB-unhealthy.

## Future: fully remove the app-host nginx (the real fix)

1. **Golden AMI (Packer):** bake the app + its systemd unit into the AMI so a launched instance is
   ready with no bootstrap placeholder. The ALB then health-checks the real app from launch; revert
   `health_check_type` to `ELB` for full self-healing, and delete the nginx bootstrap user-data + the
   `roles/{backend,web,pager8_backend}` nginx stop/remove tasks.
2. **TLS at the ALB via ACM:** request/import an ACM cert, add an HTTPS(443) listener on the ALB, and
   move the tooling (jenkins/sonarqube/grafana) behind ALBs — retiring the per-host nginx TLS vhosts.
3. **Native health checks:** once the app is always present, target-group health checks use the app's
   own readiness endpoint directly.

Only after steps 1-3 is nginx fully gone from the estate.
