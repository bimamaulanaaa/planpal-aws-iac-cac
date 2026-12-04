
variable "name_prefix" {
  type        = string
  description = "Naming prefix used to construct resource identifiers and tags (e.g. myproject-myapp-dev)."

  validation {
    condition     = length(trimspace(var.name_prefix)) > 0
    error_message = "name_prefix must not be empty."
  }
}

variable "network" {
  type = object({
    private_subnet_ids = list(string)
    security_group_id  = string
  })

  description = <<-EOT
    Where the DB lives + which security group controls ingress.

    private_subnet_ids: at least 2 private subnets in different AZs (required by Multi-AZ).
    security_group_id:  SG that allows 5432 from the backend SG only.
  EOT

  validation {
    condition     = length(var.network.private_subnet_ids) >= 2
    error_message = "RDS Multi-AZ requires at least 2 private subnets in different AZs."
  }
}

variable "db_config" {
  type = object({
    engine_version = optional(string, "16")

    instance_class       = optional(string, "db.t4g.small")
    allocated_storage_gb = optional(number, 20)
    storage_type         = optional(string, "gp3")
    storage_encrypted    = optional(bool, true)

    master_username = optional(string, "planpal")
    database_name   = optional(string, "planpal")
    port            = optional(number, 5432)

    multi_az              = optional(bool, true)
    backup_retention_days = optional(number, 7)
    backup_window         = optional(string, "16:00-17:00")
    maintenance_window    = optional(string, "Sun:17:00-Sun:19:00")
    deletion_protection   = optional(bool, false)
    skip_final_snapshot   = optional(bool, true)

    performance_insights_enabled = optional(bool, false)
    auto_minor_version_upgrade   = optional(bool, true)
  })

  default = {}

  description = <<-EOT
    RDS Postgres configuration. All fields optional with prd-grade defaults.

    Override only what you need per env:

      db_config = {
        instance_class       = "db.t4g.medium"
        allocated_storage_gb = 100
        multi_az             = true
        deletion_protection  = true
        skip_final_snapshot  = false
      }

      db_config = {
        instance_class       = "db.t4g.micro"
        multi_az             = false
        backup_retention_days = 1
      }
  EOT

  validation {
    condition     = var.db_config.allocated_storage_gb >= 20
    error_message = "RDS minimum allocated storage is 20 GB."
  }

  validation {
    condition     = contains(["gp3", "gp2", "io1", "io2"], var.db_config.storage_type)
    error_message = "storage_type must be one of gp3, gp2, io1, io2."
  }

  validation {
    condition     = var.db_config.port >= 1024 && var.db_config.port <= 65535
    error_message = "port must be in the range 1024-65535."
  }
}
