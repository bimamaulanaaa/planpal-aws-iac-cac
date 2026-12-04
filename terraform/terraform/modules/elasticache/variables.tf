variable "name" {
  description = "Replication group identifier. Also used to derive the subnet-group name."
  type        = string
}

variable "component" {
  description = "Component tag applied to the replication group and subnet group (required by policy/main.rego)."
  type        = string
  default     = "cache"
}

variable "node_type" {
  description = "ElastiCache node type."
  type        = string
  default     = "cache.t4g.micro"
}

variable "engine_version" {
  description = "Redis engine version."
  type        = string
  default     = "7.1"
}

variable "replica_count" {
  description = "Number of read replicas. 0 = single node (no HA). >=1 enables multi-AZ + automatic failover."
  type        = number
  default     = 0

  validation {
    condition     = var.replica_count >= 0 && var.replica_count <= 5
    error_message = "replica_count must be between 0 and 5."
  }
}

variable "subnet_ids" {
  description = "Subnet IDs for the ElastiCache subnet group. Must span multiple AZs when replica_count > 0."
  type        = list(string)
}

variable "security_group_id" {
  description = "Security group attached to the cluster nodes."
  type        = string
}

variable "port" {
  description = "TCP port the Redis endpoint listens on."
  type        = number
  default     = 6379
}

variable "tags" {
  description = "Extra tags applied to the replication group and subnet group (merged with Name + Component)."
  type        = map(string)
  default     = {}
}
