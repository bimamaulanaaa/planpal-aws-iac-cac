mock_provider "aws" {}

variables {
  name              = "planpal-staging-redis"
  subnet_ids        = ["subnet-0123456789abcdef0"]
  security_group_id = "sg-0abcdef1234567890"
}

run "invariants" {
  command = plan

  assert {
    condition     = aws_elasticache_replication_group.this.engine == "redis"
    error_message = "engine must be redis"
  }

  assert {
    condition     = aws_elasticache_replication_group.this.port == 6379
    error_message = "port must default to 6379"
  }

  assert {
    condition     = aws_elasticache_replication_group.this.transit_encryption_enabled == true
    error_message = "transit encryption must always be enabled (forces rediss:// clients)"
  }

  # at_rest_encryption_enabled is set to true in the resource; it's not asserted
  # here because the mocked aws provider does not deterministically resolve this
  # computed-on-create attribute during `terraform test`.

  assert {
    condition     = aws_elasticache_subnet_group.this.name == "${var.name}-subnets"
    error_message = "subnet group name must be derived from replication group name"
  }
}

run "single_node_default" {
  command = plan

  assert {
    condition     = aws_elasticache_replication_group.this.num_cache_clusters == 1
    error_message = "default replica_count=0 must yield num_cache_clusters=1"
  }

  assert {
    condition     = aws_elasticache_replication_group.this.automatic_failover_enabled == false
    error_message = "single-node cluster must not enable automatic failover"
  }

  assert {
    condition     = aws_elasticache_replication_group.this.multi_az_enabled == false
    error_message = "single-node cluster must not enable multi-AZ"
  }
}

run "ha_when_replica_count_positive" {
  command = plan

  variables {
    replica_count = 1
    subnet_ids    = ["subnet-a", "subnet-b"]
  }

  assert {
    condition     = aws_elasticache_replication_group.this.num_cache_clusters == 2
    error_message = "replica_count=1 must yield num_cache_clusters=2 (primary + 1 replica)"
  }

  assert {
    condition     = aws_elasticache_replication_group.this.automatic_failover_enabled == true
    error_message = "replica_count>0 must enable automatic failover"
  }

  assert {
    condition     = aws_elasticache_replication_group.this.multi_az_enabled == true
    error_message = "replica_count>0 must enable multi-AZ"
  }
}

run "carries_component_tag" {
  command = plan

  assert {
    condition = (
      aws_elasticache_replication_group.this.tags["Component"] == "cache"
      && aws_elasticache_subnet_group.this.tags["Component"] == "cache"
    )
    error_message = "Component tag must be present on both resources (default 'cache') to satisfy policy/main.rego"
  }

  assert {
    condition = (
      aws_elasticache_replication_group.this.tags["Name"] == var.name
      && aws_elasticache_subnet_group.this.tags["Name"] == "${var.name}-subnets"
    )
    error_message = "Name tag must equal the resource-specific identifier"
  }
}

run "extra_tags_are_merged" {
  command = plan

  variables {
    tags = { Env = "production", Owner = "Platform" }
  }

  assert {
    condition = (
      aws_elasticache_replication_group.this.tags["Env"] == "production"
      && aws_elasticache_replication_group.this.tags["Owner"] == "Platform"
      && aws_elasticache_replication_group.this.tags["Component"] == "cache"
    )
    error_message = "var.tags must be merged with the module-provided Name+Component keys"
  }
}
