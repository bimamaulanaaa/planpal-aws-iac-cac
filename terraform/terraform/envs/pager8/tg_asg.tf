locals {
  pager8_user_data = <<EOT
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y nginx
cat > /etc/nginx/sites-available/default <<'NGINX'
server {
  listen ${var.port} default_server;
  location = ${var.health_path} { return 200 'ok'; }
  location / { return 200 'pager8 placeholder'; }
}
NGINX
systemctl enable --now nginx
systemctl restart nginx
EOT
}

module "pager8_backend" {
  source = "../../modules/tg_asg"

  name_prefix  = local.name_prefix
  tags         = local.tags
  service_name = "api"
  component    = "api"
  ansible_role = "pager8_backend"

  network = {
    vpc_id             = data.terraform_remote_state.global.outputs.vpc_id
    private_subnet_ids = values(data.terraform_remote_state.production.outputs.private_subnet_ids)
    security_group_ids = [aws_security_group.pager8.id]
  }

  instance_config = {
    ami_id                = data.aws_ami.backend.id
    instance_type         = var.instance_type
    instance_profile_name = module.iam.instance_profile_names["api"]
    user_data             = local.pager8_user_data
    root_volume_gb        = 20
  }

  asg_config = {
    min_size                  = var.min_size
    max_size                  = var.max_size
    desired_capacity          = var.desired_capacity
    health_check_type         = "ELB"
    health_check_grace_period = 600
  }

  target_group = {
    port                 = var.port
    health_check_path    = var.health_path
    health_check_matcher = "200-299"
  }

  listener_rule = {
    enabled       = true
    listener_arn  = data.terraform_remote_state.production.outputs.alb_https_listener_arn
    priority      = var.listener_rule_priority
    path_patterns = ["/v1/*", "/healthz"]
  }
}
