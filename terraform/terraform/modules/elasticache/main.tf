resource "aws_elasticache_subnet_group" "this" {
  name       = "${var.name}-subnets"
  subnet_ids = var.subnet_ids
  tags = merge(
    {
      Name      = "${var.name}-subnets"
      Component = var.component
    },
    var.tags,
  )
}

resource "aws_elasticache_replication_group" "this" {
  # checkov:skip=CKV_AWS_31:Auth token would require secret rotation infra; VPC + SG isolation + TLS-in-transit are the primary controls for this internal-only cache
  # checkov:skip=CKV_AWS_191:Uses aws/elasticache KMS key (AWS-managed); CMK adds cost + rotation ops without material benefit for a cache with 24h-TTL non-sensitive data
  # checkov:skip=CKV2_AWS_50:Multi-AZ + automatic failover is intentionally variable via replica_count (0 = stg single-node cost-optimized, >0 = prd HA). Prd sets replica_count=1 so this check passes for the prd instance; only the stg single-node case triggers the skip.
  replication_group_id = var.name
  description          = "${var.name} redis"

  engine         = "redis"
  engine_version = var.engine_version
  node_type      = var.node_type
  port           = var.port

  # replica_count = 0 -> single node cluster (num_cache_clusters = 1).
  # replica_count > 0 -> HA with automatic failover + multi-AZ.
  num_cache_clusters         = 1 + var.replica_count
  automatic_failover_enabled = var.replica_count > 0
  multi_az_enabled           = var.replica_count > 0

  subnet_group_name  = aws_elasticache_subnet_group.this.name
  security_group_ids = [var.security_group_id]

  # Encryption in transit forces clients to use rediss:// URLs.
  transit_encryption_enabled = true
  at_rest_encryption_enabled = true

  apply_immediately = true

  tags = merge(
    {
      Name      = var.name
      Component = var.component
    },
    var.tags,
  )
}
