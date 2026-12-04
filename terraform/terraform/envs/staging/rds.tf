module "rds" {
  source = "../../modules/rds"

  name_prefix = local.name_prefix

  network = {
    private_subnet_ids = [for s in aws_subnet.private : s.id]
    security_group_id  = aws_security_group.rds.id
  }

  db_config = {
    instance_class       = var.rds_instance_class
    allocated_storage_gb = var.rds_allocated_storage_gb
    multi_az             = false
    deletion_protection  = false
    skip_final_snapshot  = true
  }
}
