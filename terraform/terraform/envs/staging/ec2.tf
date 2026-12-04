module "nats" {
  source = "../../modules/ec2"

  name_prefix  = local.name_prefix
  tags         = local.tags
  service_name = "nats"
  component    = "broker"
  ansible_role = "nats"

  subnet_id         = aws_subnet.private["a"].id
  availability_zone = aws_subnet.private["a"].availability_zone

  security_group_id     = aws_security_group.nats.id
  instance_profile_name = module.iam.instance_profile_names["nats"]

  ami_id               = data.aws_ami.planpal_base.id
  instance_type        = var.nats_instance_type
  root_volume_size_gb  = 8
  data_volume_sizes_gb = [var.nats_data_volume_size_gb]
}
