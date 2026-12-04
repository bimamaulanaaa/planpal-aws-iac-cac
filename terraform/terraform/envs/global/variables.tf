variable "aws_region" {
  type        = string
  description = "AWS region for the global stack."
  default     = "ap-southeast-3"
}

variable "project" {
  type        = string
  description = "Project name used in default_tags and resource name prefixes."
  default     = "planpal"
}

variable "component" {
  type        = string
  description = "Component tag value for default_tags (required by policy)."
  default     = "network"
}

variable "vpc_id" {
  type        = string
  description = "Existing VPC id (manually created) to import into Terraform."
}

variable "vpc_cidr" {
  type        = string
  description = "CIDR block of the existing VPC. Must match AWS exactly to keep import clean."
}

variable "egress_subnet_cidr" {
  type        = string
  description = "CIDR for the egress public subnet that hosts the shared NAT Gateway."
}

variable "egress_subnet_az" {
  type        = string
  description = "AZ suffix for the egress subnet (e.g. \"a\")."
}

variable "public_domain" {
  type        = string
  description = "Public DNS apex managed in Route 53 (parent zone for staging/production records)."
}

variable "private_domain" {
  type        = string
  description = "Private DNS apex managed in Route 53 (associated to the VPC)."
}

variable "tooling_subnet_az" {
  type        = string
  description = "AZ suffix for both tooling subnets (e.g. \"a\")."
  default     = "a"
}

variable "tooling_public_subnet_cidr" {
  type        = string
  description = "CIDR for the tooling public subnet (hosts OpenVPN)."
  default     = "10.8.254.0/28"
}

variable "tooling_private_subnet_cidr" {
  type        = string
  description = "CIDR for the tooling private subnet (hosts SonarQube, Jenkins, observability)."
  default     = "10.8.32.0/24"
}

variable "vpn_client_cidr" {
  type        = string
  description = "Source CIDR AWS security groups should whitelist for VPN traffic. This is the OpenVPN EC2's own subnet (10.8.254.0/28) because the OpenVPN server MASQUERADEs client traffic to its own private IP before forwarding into the VPC -- so SGs see packets with source = OpenVPN box IP, NOT the client's virtual tunnel IP in 10.100.0.0/24."
  default     = "10.8.254.0/28"
}

variable "observability_instance_type" {
  type        = string
  description = "EC2 instance type for the observability host running VictoriaMetrics, Loki, Tempo, and Grafana."
  default     = "t3.medium"
}

variable "observability_data_volume_size_gb" {
  type        = number
  description = "gp3 data volume size in GB for the observability host metrics, Loki, and Tempo storage."
  default     = 50
}

