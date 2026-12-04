# Managed Redis via ElastiCache — additive alongside the legacy EC2-based
# module "redis" in ec2.tf. Cutover (secret update + backend restart +
# removal of the EC2 redis module) is a follow-up PR.
#
# stg is single-node / single-AZ. Prod is multi-AZ (see envs/production/elasticache.tf).
module "redis_elasticache" {
  source = "../../modules/elasticache"

  name              = "${local.name_prefix}-redis"
  node_type         = "cache.t4g.micro"
  replica_count     = 0                            # single node, single AZ
  subnet_ids        = [aws_subnet.private["a"].id] # first AZ only
  security_group_id = aws_security_group.redis.id
  tags              = local.tags
}
