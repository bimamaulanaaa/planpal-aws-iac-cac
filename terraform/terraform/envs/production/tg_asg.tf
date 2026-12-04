data "aws_ami" "planpal_base" {
  most_recent = true
  owners      = ["self"]

  filter {
    name   = "name"
    values = ["planpal-base-*"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

data "aws_ami" "planpal_backend" {
  most_recent = true
  owners      = ["self"]

  filter {
    name   = "name"
    values = ["planpal-backend-*"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

data "aws_ami" "planpal_web" {
  most_recent = true
  owners      = ["self"]

  filter {
    name   = "name"
    values = ["planpal-web-*"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

locals {

  backend_user_data = <<-EOT
    #!/bin/bash
    set -e
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y
    apt-get install -y nginx
    cat > /etc/nginx/sites-available/default <<'NGINX'
    server {
      listen ${var.backend_port} default_server;
      default_type text/html;

      location = ${var.backend_health_path} {
        add_header Content-Type "application/json";
        return 503 '{"status":"unavailable","mock":true,"note":"awaiting Ansible deploy"}';
      }

      location / {
        return 200 '<!doctype html><html><head><title>PlanPal Backend</title></head><body><h1>PlanPal Backend Placeholder</h1><p>This is the bootstrap placeholder. Ansible will replace this with the real Rust API.</p><p>Health: <a href="${var.backend_health_path}">${var.backend_health_path}</a></p></body></html>';
      }
    }
    NGINX
    systemctl enable --now nginx
    systemctl reload nginx
  EOT

  web_user_data = <<-EOT
    #!/bin/bash
    set -e
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y
    apt-get install -y nginx
    cat > /etc/nginx/sites-available/default <<'NGINX'
    server {
      listen ${var.web_port} default_server;
      default_type text/html;

      location / {
        return 503 '<!doctype html><html><head><title>PlanPal Web</title></head><body><h1>PlanPal Web Placeholder</h1><p>This is the bootstrap placeholder. Ansible will replace this with the real Next.js bundle.</p></body></html>';
      }
    }
    NGINX
    systemctl enable --now nginx
    systemctl reload nginx
  EOT

}

module "backend" {
  source = "../../modules/tg_asg"

  name_prefix  = local.name_prefix
  tags         = local.tags
  service_name = "backend"
  component    = "api"
  ansible_role = "backend"

  network = {
    vpc_id             = data.terraform_remote_state.global.outputs.vpc_id
    private_subnet_ids = values(module.subnets.private_subnet_ids)
    security_group_ids = [aws_security_group.backend.id]
  }

  instance_config = {
    ami_id                = data.aws_ami.planpal_backend.id
    instance_type         = var.backend_instance_type
    instance_profile_name = module.iam.instance_profile_names["backend"]
    user_data             = local.backend_user_data
    root_volume_gb        = 20
  }

  asg_config = {
    min_size                  = var.backend_min_size
    max_size                  = var.backend_max_size
    desired_capacity          = var.backend_desired_capacity
    health_check_type         = "EC2"
    health_check_grace_period = 600
  }

  target_group = {
    port                 = var.backend_port
    health_check_path    = var.backend_health_path
    health_check_matcher = "200-299"
  }
}

module "web" {
  source = "../../modules/tg_asg"

  name_prefix  = local.name_prefix
  tags         = local.tags
  service_name = "web"
  component    = "web"
  ansible_role = "web"

  network = {
    vpc_id             = data.terraform_remote_state.global.outputs.vpc_id
    private_subnet_ids = values(module.subnets.private_subnet_ids)
    security_group_ids = [aws_security_group.web.id]
  }

  instance_config = {
    ami_id                = data.aws_ami.planpal_web.id
    instance_type         = var.web_instance_type
    instance_profile_name = module.iam.instance_profile_names["web"]
    user_data             = local.web_user_data
    root_volume_gb        = 12
  }

  asg_config = {
    min_size                  = var.web_min_size
    max_size                  = var.web_max_size
    desired_capacity          = var.web_desired_capacity
    health_check_type         = "EC2"
    health_check_grace_period = 600
  }

  target_group = {
    port                 = var.web_port
    health_check_path    = var.web_health_path
    health_check_matcher = "200-399"
  }
}

