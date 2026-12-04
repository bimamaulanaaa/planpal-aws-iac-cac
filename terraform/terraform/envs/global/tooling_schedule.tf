module "office_hours" {
  source = "../../modules/office_hours"

  name_prefix              = var.project
  region                   = var.aws_region
  permissions_boundary_arn = data.aws_iam_policy.learner_boundary.arn

  instance_ids = [
    module.ec2_sonarqube.instance_ids[0],
  ]
}
