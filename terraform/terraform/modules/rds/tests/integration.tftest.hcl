provider "aws" {
  region = "ap-southeast-3"
}

variables {
  name_prefix = "planpal-dev"

  network = {
    private_subnet_ids = [
      "subnet-aaaaaaaaaaaaaaaaa",
      "subnet-bbbbbbbbbbbbbbbbb",
    ]
    security_group_id = "sg-ccccccccccccccccc"
  }

  db_config = {
    instance_class        = "db.t4g.micro"
    allocated_storage_gb  = 20
    multi_az              = false
    backup_retention_days = 1
    deletion_protection   = false
    skip_final_snapshot   = true
  }
}

run "rds_provisioned" {
  command = apply

  assert {
    condition     = length(output.instance_id) > 0
    error_message = "instance_id output must be populated after apply"
  }

  assert {
    condition     = can(regex("^arn:aws:rds:", output.instance_arn))
    error_message = "instance_arn output must be a valid RDS ARN"
  }

  assert {
    condition     = output.port == 5432
    error_message = "port output should be 5432 by default"
  }

  assert {
    condition     = output.database_name == "planpal"
    error_message = "database_name output should default to planpal"
  }
}

run "managed_master_secret_exposed" {
  command = apply

  assert {
    condition     = can(regex("^arn:aws:secretsmanager:", output.master_secret_arn))
    error_message = "master_secret_arn output must reference a Secrets Manager secret"
  }

  assert {
    condition     = length(output.master_kms_key_id) > 0
    error_message = "master_kms_key_id output must be populated (managed password encrypted by KMS)"
  }
}

run "subnet_and_parameter_group_outputs_present" {
  command = apply

  assert {
    condition     = output.subnet_group_name == "${var.name_prefix}-rds-subnet-group"
    error_message = "subnet_group_name should follow the name_prefix convention"
  }

  assert {
    condition     = length(output.parameter_group_name) > 0
    error_message = "parameter_group_name output must be populated"
  }
}
