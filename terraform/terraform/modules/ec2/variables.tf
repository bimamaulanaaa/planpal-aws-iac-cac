variable "name_prefix" {
  type        = string
  description = "Naming prefix for resource names and the Name tag."

  validation {
    condition     = length(trimspace(var.name_prefix)) > 0
    error_message = "name_prefix must be a non-empty string."
  }
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Extra tags merged onto taggable resources. Project/Owner/Env come from the provider default_tags."
}

variable "service_name" {
  type        = string
  description = "Short service name - used in resource Name tags and the default boot-log. e.g. `redis`, `nats`, `sonarqube`, `atlantis`."

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.service_name))
    error_message = "service_name must be lowercase, hyphens allowed."
  }
}

variable "component" {
  type        = string
  description = "Tag value for Component. e.g. `cache`, `broker`, `ci`, `observability`."
}

variable "ansible_role" {
  type        = string
  description = "Tag value for AnsibleRole - Ansible's dynamic inventory groups by this. e.g. `redis`, `nats`, `atlantis`."
}

variable "subnet_id" {
  type        = string
  description = "Subnet id to launch in. Must match availability_zone when a data volume is created."
}

variable "availability_zone" {
  type        = string
  default     = null
  description = "AZ to pin the data EBS volumes in (EBS is AZ-scoped, so it must match the subnet's AZ). Required only when data_volume_sizes_gb is non-empty."
}

variable "instance_count" {
  type        = number
  default     = 1
  description = "Number of identical instances to launch. Use > 1 for a stateless fleet (e.g. Docker hosts behind a target group)."

  validation {
    condition     = var.instance_count >= 1
    error_message = "instance_count must be >= 1."
  }
}

variable "security_group_id" {
  type        = string
  description = "Primary SG attached to the instance. Defines who can reach it on the service port."
}

variable "additional_security_group_ids" {
  type        = list(string)
  default     = []
  description = "Extra SG ids attached alongside security_group_id (e.g. a shared egress SG)."
}

variable "associate_public_ip_address" {
  type        = bool
  default     = null
  description = "Whether to assign a public IP. null uses the subnet's default (private subnets get none); set true only for a public-subnet host."
}

variable "instance_profile_name" {
  type        = string
  default     = null
  description = "IAM instance profile name attached to the instance (SSM access + service-specific perms). null attaches no profile."
}

variable "ami_id" {
  type        = string
  default     = null
  description = "Explicit AMI id to launch. When null (default), the newest AMI matching ami_name_filter owned by ami_owners is resolved."
}

variable "ami_name_filter" {
  type        = string
  default     = null
  description = "AMI name filter used when ami_id is null. null derives the Ubuntu 24.04 LTS filter from ami_architecture; set a string to override."
}

variable "ami_architecture" {
  type        = string
  default     = "amd64"
  description = "CPU architecture for the derived Ubuntu 24.04 AMI filter when ami_name_filter is null. Use arm64 for Graviton (t4g) once the workload is ARM-built."

  validation {
    condition     = contains(["amd64", "arm64"], var.ami_architecture)
    error_message = "ami_architecture must be either \"amd64\" or \"arm64\"."
  }
}

variable "ami_owners" {
  type        = list(string)
  default     = ["099720109477"]
  description = "AMI owner account ids for the lookup when ami_id is null. Default: Canonical."
}

variable "instance_type" {
  type        = string
  description = "EC2 instance type. Must be in the learner-allowed list (t3.*/t4g.* nano-medium)."
  default     = "t3.small"
}

variable "detailed_monitoring" {
  type        = bool
  default     = true
  description = "Enable EC2 detailed (1-minute) monitoring. Keep true for prod services; set false on low-priority tooling hosts to save cost."
}

variable "user_data" {
  type        = string
  default     = null
  description = "Cloud-init / shell bootstrap for the instance (e.g. install Docker + run a container). null uses a minimal boot-log placeholder (real provisioning via Ansible)."
}

variable "root_volume_size_gb" {
  type        = number
  description = "Root EBS size in GB (OS + container images)."
  default     = 8
}

variable "data_volume_sizes_gb" {
  type        = list(number)
  description = "One persistent gp3 data volume per entry, sized per entry (GB), attached one-to-one to the instances. Empty (default) creates no data volumes. When non-empty, the list length must equal instance_count."
  default     = []
}

variable "data_volume_device_name" {
  type        = string
  default     = "/dev/sdf"
  description = "Block device name for each data volume when data_volume_sizes_gb is non-empty."
}

variable "kms_key_arn" {
  type        = string
  description = "CMK ARN for root + data EBS encryption. null -> AWS-managed EBS key."
  default     = null
}

variable "metadata_http_put_response_hop_limit" {
  type        = number
  description = "IMDSv2 hop limit. Set to 2 for hosts running Docker containers that must reach the metadata service via bridge networking (e.g. Bitbucket self-hosted runner)."
  default     = 1

  validation {
    condition     = var.metadata_http_put_response_hop_limit >= 1 && var.metadata_http_put_response_hop_limit <= 64
    error_message = "metadata_http_put_response_hop_limit must be between 1 and 64."
  }
}
