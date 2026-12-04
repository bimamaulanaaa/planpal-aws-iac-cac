resource "aws_db_subnet_group" "this" {
  name        = "${var.name_prefix}-rds-subnet-group"
  description = "Private subnets for ${var.name_prefix} RDS."
  subnet_ids  = var.network.private_subnet_ids

  tags = {
    Name      = "${var.name_prefix}-rds-subnet-group"
    Component = "db"
  }
}

resource "aws_db_parameter_group" "this" {
  name        = "${var.name_prefix}-rds-pg-postgres${replace(var.db_config.engine_version, ".", "")}"
  family      = "postgres${var.db_config.engine_version}"
  description = "Postgres ${var.db_config.engine_version} parameters for ${var.name_prefix}."

  tags = {
    Name      = "${var.name_prefix}-rds-pg-postgres${replace(var.db_config.engine_version, ".", "")}"
    Component = "db"
  }

  lifecycle {
    ignore_changes = [description]
  }
}

resource "aws_db_instance" "this" {
  identifier = "${var.name_prefix}-rds-postgres"

  engine         = "postgres"
  engine_version = var.db_config.engine_version
  instance_class = var.db_config.instance_class

  allocated_storage = var.db_config.allocated_storage_gb
  storage_type      = var.db_config.storage_type
  storage_encrypted = true

  db_subnet_group_name   = aws_db_subnet_group.this.name
  parameter_group_name   = aws_db_parameter_group.this.name
  vpc_security_group_ids = [var.network.security_group_id]
  publicly_accessible    = false

  username = var.db_config.master_username
  db_name  = var.db_config.database_name
  port     = var.db_config.port

  manage_master_user_password = true

  multi_az                  = var.db_config.multi_az
  backup_retention_period   = var.db_config.backup_retention_days
  backup_window             = var.db_config.backup_window
  maintenance_window        = var.db_config.maintenance_window
  deletion_protection       = var.db_config.deletion_protection
  skip_final_snapshot       = var.db_config.skip_final_snapshot
  final_snapshot_identifier = var.db_config.skip_final_snapshot ? null : "${var.name_prefix}-rds-postgres-final"

  performance_insights_enabled = var.db_config.performance_insights_enabled
  auto_minor_version_upgrade   = var.db_config.auto_minor_version_upgrade

  tags = {
    Name      = "${var.name_prefix}-rds-postgres"
    Component = "db"
  }
}
