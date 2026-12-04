module "rds" {
  source = "../../modules/rds"

  name_prefix = local.name_prefix

  network = {
    private_subnet_ids = values(module.subnets.private_subnet_ids)
    security_group_id  = aws_security_group.rds.id
  }

  db_config = {
    instance_class       = var.rds_instance_class
    allocated_storage_gb = var.rds_allocated_storage_gb
    multi_az             = var.rds_multi_az
    deletion_protection  = true
    skip_final_snapshot  = false
  }
}
