

resource "aws_eip" "openvpn" {
  domain = "vpc"

  tags = {
    Name      = "${var.project}-openvpn-eip"
    Component = "network"
  }
}

module "ec2_openvpn" {
  source = "../../modules/ec2"

  name_prefix  = var.project
  service_name = "openvpn"
  component    = "network"
  ansible_role = "openvpn"

  subnet_id                   = aws_subnet.tooling_public.id
  availability_zone           = aws_subnet.tooling_public.availability_zone
  security_group_id           = aws_security_group.openvpn.id
  instance_profile_name       = aws_iam_instance_profile.tooling["openvpn"].name
  associate_public_ip_address = true

  ami_id              = data.aws_ami.planpal_base.id
  instance_type       = "t3.small"
  root_volume_size_gb = 8
  detailed_monitoring = false
}

resource "aws_eip_association" "openvpn" {
  instance_id   = module.ec2_openvpn.instance_ids[0]
  allocation_id = aws_eip.openvpn.id
}

module "ec2_ai_runner" {
  source = "../../modules/ec2"

  name_prefix  = var.project
  service_name = "ai-runner"
  component    = "ci"
  ansible_role = "ai_runner"

  subnet_id             = aws_subnet.tooling_private.id
  availability_zone     = aws_subnet.tooling_private.availability_zone
  security_group_id     = aws_security_group.ai_runner.id
  instance_profile_name = aws_iam_instance_profile.tooling["ai-runner"].name

  ami_id              = data.aws_ami.planpal_base.id
  instance_type       = "t3.medium"
  root_volume_size_gb = 40
  detailed_monitoring = false

  metadata_http_put_response_hop_limit = 2
}

module "ec2_sonarqube" {
  source = "../../modules/ec2"

  name_prefix  = var.project
  service_name = "sonarqube"
  component    = "observability"
  ansible_role = "sonarqube"

  subnet_id             = aws_subnet.tooling_private.id
  availability_zone     = aws_subnet.tooling_private.availability_zone
  security_group_id     = aws_security_group.sonarqube.id
  instance_profile_name = aws_iam_instance_profile.tooling["sonarqube"].name

  ami_id              = data.aws_ami.planpal_base.id
  instance_type       = "t3.medium"
  root_volume_size_gb = 20
  detailed_monitoring = false
}

module "ec2_observability" {
  source = "../../modules/ec2"

  name_prefix  = var.project
  service_name = "observability"
  component    = "observability"
  ansible_role = "observability"

  subnet_id             = aws_subnet.tooling_private.id
  availability_zone     = aws_subnet.tooling_private.availability_zone
  security_group_id     = aws_security_group.observability.id
  instance_profile_name = aws_iam_instance_profile.tooling["observability"].name

  ami_id               = data.aws_ami.planpal_base.id
  instance_type        = var.observability_instance_type
  root_volume_size_gb  = 20
  data_volume_sizes_gb = [var.observability_data_volume_size_gb]
  detailed_monitoring  = false
}

module "ec2_jenkins" {
  source                = "../../modules/ec2"
  name_prefix           = var.project
  service_name          = "jenkins"
  component             = "ci-cd"
  ansible_role          = "jenkins"
  subnet_id             = aws_subnet.tooling_private.id
  availability_zone     = aws_subnet.tooling_private.availability_zone
  security_group_id     = aws_security_group.jenkins.id
  instance_profile_name = aws_iam_instance_profile.tooling["jenkins"].name
  ami_id                = data.aws_ami.planpal_base.id

  instance_type       = "t3.medium"
  root_volume_size_gb = 50
  detailed_monitoring = false

  metadata_http_put_response_hop_limit = 2
}
