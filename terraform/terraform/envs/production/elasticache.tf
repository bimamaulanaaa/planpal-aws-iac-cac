# Managed Redis via ElastiCache — additive alongside the legacy EC2-based
# module "redis" in ec2.tf. Cutover (secret update + backend restart +
# removal of the EC2 redis module) is a follow-up PR.
#
# Prod is HA: primary + 1 replica across 2 AZs with automatic failover.
# stg is single-node (see envs/staging/elasticache.tf).
module "redis_elasticache" {
  source = "../../modules/elasticache"

  name              = "${local.name_prefix}-redis"
  node_type         = "cache.t4g.micro"
  replica_count     = 1                                         # primary + replica
  subnet_ids        = values(module.subnets.private_subnet_ids) # spans all private AZs
  security_group_id = aws_security_group.redis.id
  tags              = local.tags
}
