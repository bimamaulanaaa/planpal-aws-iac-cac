module "office_hours" {
  source = "../../modules/office_hours"

  name_prefix              = local.name_prefix
  region                   = var.region
  permissions_boundary_arn = var.permissions_boundary_arn

  instance_ids = [
    module.nats.instance_ids[0],
  ]
}

resource "aws_autoscaling_schedule" "backend_stop" {
  scheduled_action_name  = "${local.name_prefix}-backend-stop"
  autoscaling_group_name = module.backend.asg_name
  min_size               = 0
  max_size               = 0
  desired_capacity       = 0
  recurrence             = "0 18 * * *"
  time_zone              = "Asia/Jakarta"
}

resource "aws_autoscaling_schedule" "backend_start" {
  scheduled_action_name  = "${local.name_prefix}-backend-start"
  autoscaling_group_name = module.backend.asg_name
  min_size               = var.backend_min_size
  max_size               = var.backend_max_size
  desired_capacity       = var.backend_desired_capacity
  recurrence             = "0 8 * * *"
  time_zone              = "Asia/Jakarta"
}

resource "aws_autoscaling_schedule" "web_stop" {
  scheduled_action_name  = "${local.name_prefix}-web-stop"
  autoscaling_group_name = module.web.asg_name
  min_size               = 0
  max_size               = 0
  desired_capacity       = 0
  recurrence             = "0 18 * * *"
  time_zone              = "Asia/Jakarta"
}

resource "aws_autoscaling_schedule" "web_start" {
  scheduled_action_name  = "${local.name_prefix}-web-start"
  autoscaling_group_name = module.web.asg_name
  min_size               = var.web_min_size
  max_size               = var.web_max_size
  desired_capacity       = var.web_desired_capacity
  recurrence             = "0 8 * * *"
  time_zone              = "Asia/Jakarta"
}
