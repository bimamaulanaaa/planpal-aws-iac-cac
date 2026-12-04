# 2-node NATS cluster in prd. Ansible cluster config (nats_peers = [nats_a, nats_b])
# is applied via the nats_cluster inventory group. Cluster gossip on port 6222
# goes over aws_security_group.nats (self = true).
module "nats_a" {
  source = "../../modules/ec2"

  name_prefix  = local.name_prefix
  service_name = "nats-a"
  component    = "broker"
  ansible_role = "nats"

  subnet_id         = module.subnets.private_subnet_ids["a"]
  availability_zone = module.subnets.private_subnets["a"].availability_zone

  security_group_id     = aws_security_group.nats.id
  instance_profile_name = module.iam.instance_profile_names["nats"]

  ami_id = data.aws_ami.planpal_base.id
  # data.aws_ami.planpal_base's root snapshot is 12 GB, so root volume must be
  # >= 12 GB. 15 GB = 12 GB floor + ~3 GB headroom for OS updates + logs.
  # NATS state lives on data_volume; no Docker/build workload on root FS.
  instance_type        = var.nats_instance_type
  root_volume_size_gb  = 15
  data_volume_sizes_gb = [var.nats_data_volume_size_gb]
}

module "nats_b" {
  source = "../../modules/ec2"

  name_prefix  = local.name_prefix
  service_name = "nats-b"
  component    = "broker"
  ansible_role = "nats"

  subnet_id         = module.subnets.private_subnet_ids["b"]
  availability_zone = module.subnets.private_subnets["b"].availability_zone

  security_group_id     = aws_security_group.nats.id
  instance_profile_name = module.iam.instance_profile_names["nats"]

  ami_id               = data.aws_ami.planpal_base.id
  instance_type        = var.nats_instance_type
  root_volume_size_gb  = 15 # see comment on module.nats_a
  data_volume_sizes_gb = [var.nats_data_volume_size_gb]
}
