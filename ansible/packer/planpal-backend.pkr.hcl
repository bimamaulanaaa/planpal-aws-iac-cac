packer {
  required_plugins {
    amazon = {
      version = ">= 1.3.0"
      source  = "github.com/hashicorp/amazon"
    }
    ansible = {
      version = ">= 1.1.0"
      source  = "github.com/hashicorp/ansible"
    }
  }
}

variable "aws_region" {
  type    = string
  default = "ap-southeast-3"
}

variable "project" {
  type    = string
  default = "planpal"
}

variable "ami_name_suffix" {
  type        = string
  default     = ""
  description = "Optional suffix appended to AMI name (e.g. CI build number). Empty defaults to timestamp."
}

variable "instance_type" {
  type    = string
  default = "t3.small"
}

locals {
  ami_name = var.ami_name_suffix != "" ? "${var.project}-backend-${var.ami_name_suffix}" : "${var.project}-backend-{{timestamp}}"
}

source "amazon-ebs" "planpal_backend" {
  region          = var.aws_region
  instance_type   = var.instance_type
  ssh_username    = "ubuntu"
  ami_name        = local.ami_name
  ami_description = "planpal backend image: base + planpal service user + install tree"

  source_ami_filter {
    filters = {
      name                = "ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"
      root-device-type    = "ebs"
      virtualization-type = "hvm"
    }
    owners      = ["099720109477"]
    most_recent = true
  }

  launch_block_device_mappings {
    device_name           = "/dev/sda1"
    volume_size           = 12
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  tags = {
    Name      = local.ami_name
    Project   = var.project
    Component = "ami"
    Role      = "backend"
    BuiltBy   = "packer"
    BaseImage = "ubuntu-24.04"
  }

  snapshot_tags = {
    Name      = "${local.ami_name}-snapshot"
    Project   = var.project
    Component = "ami"
    Role      = "backend"
  }
}

build {
  name    = "planpal-backend"
  sources = ["source.amazon-ebs.planpal_backend"]

  provisioner "ansible" {
    playbook_file = "${path.root}/ansible/playbook-backend.yml"
    user          = "ubuntu"
    use_proxy     = false
    extra_arguments = [
      "--extra-vars", "ansible_python_interpreter=/usr/bin/python3",
    ]
  }
}
