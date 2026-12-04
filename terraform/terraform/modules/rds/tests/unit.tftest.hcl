mock_provider "aws" {}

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
    engine_version        = "16"
    instance_class        = "db.t4g.small"
    allocated_storage_gb  = 20
    storage_type          = "gp3"
    storage_encrypted     = true
    master_username       = "planpal"
    database_name         = "planpal"
    port                  = 5432
    multi_az              = true
    backup_retention_days = 7
    deletion_protection   = true
    skip_final_snapshot   = false
  }
}

run "subnet_group_uses_provided_subnets" {
  command = plan

  assert {
    condition     = length(aws_db_subnet_group.this.subnet_ids) == 2
    error_message = "db subnet group must include all provided private subnets"
  }

  assert {
    condition     = aws_db_subnet_group.this.tags["Component"] == "db"
    error_message = "db subnet group must carry Component=db tag"
  }
}

run "parameter_group_family_matches_engine_version" {
  command = plan

  assert {
    condition     = aws_db_parameter_group.this.family == "postgres${var.db_config.engine_version}"
    error_message = "parameter group family must equal postgres<engine_version>"
  }

  assert {
    condition     = aws_db_parameter_group.this.tags["Component"] == "db"
    error_message = "parameter group must carry Component=db tag"
  }
}

run "instance_security_invariants" {
  command = plan

  assert {
    condition     = aws_db_instance.this.publicly_accessible == false
    error_message = "RDS instance must never be publicly accessible"
  }

  assert {
    condition     = aws_db_instance.this.storage_encrypted == true
    error_message = "RDS storage must be encrypted"
  }

  assert {
    condition     = aws_db_instance.this.manage_master_user_password == true
    error_message = "RDS must use AWS-managed master user password"
  }

  assert {
    condition     = aws_db_instance.this.deletion_protection == true
    error_message = "RDS deletion_protection must be true in this test config"
  }

  assert {
    condition     = aws_db_instance.this.tags["Component"] == "db"
    error_message = "RDS instance must carry Component=db tag"
  }
}

run "instance_wired_to_subnet_group_and_parameter_group" {
  command = plan

  assert {
    condition     = aws_db_instance.this.db_subnet_group_name == aws_db_subnet_group.this.name
    error_message = "RDS instance must use the module's db_subnet_group"
  }

  assert {
    condition     = aws_db_instance.this.parameter_group_name == aws_db_parameter_group.this.name
    error_message = "RDS instance must use the module's parameter_group"
  }

  assert {
    condition     = contains(aws_db_instance.this.vpc_security_group_ids, var.network.security_group_id)
    error_message = "RDS instance must attach the provided security group"
  }
}

run "final_snapshot_identifier_when_skip_disabled" {
  command = plan

  assert {
    condition     = aws_db_instance.this.skip_final_snapshot == false
    error_message = "skip_final_snapshot should be false in this test"
  }

  assert {
    condition     = aws_db_instance.this.final_snapshot_identifier == "${var.name_prefix}-rds-postgres-final"
    error_message = "final_snapshot_identifier must be set when skip_final_snapshot=false"
  }
}

run "final_snapshot_identifier_null_when_skip_enabled" {
  command = plan

  variables {
    db_config = {
      skip_final_snapshot = true
    }
  }

  assert {
    condition     = aws_db_instance.this.final_snapshot_identifier == null
    error_message = "final_snapshot_identifier must be null when skip_final_snapshot=true"
  }
}

run "reject_blank_name_prefix" {
  command = plan

  variables {
    name_prefix = "   "
  }

  expect_failures = [var.name_prefix]
}

run "reject_single_subnet_for_multi_az" {
  command = plan

  variables {
    network = {
      private_subnet_ids = ["subnet-aaaaaaaaaaaaaaaaa"]
      security_group_id  = "sg-ccccccccccccccccc"
    }
  }

  expect_failures = [var.network]
}

run "reject_undersized_storage" {
  command = plan

  variables {
    db_config = {
      allocated_storage_gb = 10
    }
  }

  expect_failures = [var.db_config]
}

run "reject_invalid_storage_type" {
  command = plan

  variables {
    db_config = {
      storage_type = "magnetic"
    }
  }

  expect_failures = [var.db_config]
}

run "reject_out_of_range_port" {
  command = plan

  variables {
    db_config = {
      port = 80
    }
  }

  expect_failures = [var.db_config]
}
