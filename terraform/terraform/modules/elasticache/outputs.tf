output "primary_endpoint_address" {
  description = "Endpoint address of the primary node. Clients connect here for reads + writes."
  value       = aws_elasticache_replication_group.this.primary_endpoint_address
}

output "reader_endpoint_address" {
  description = "Read-only endpoint. Only meaningful when replica_count > 0."
  value       = aws_elasticache_replication_group.this.reader_endpoint_address
}

output "port" {
  description = "TCP port the Redis endpoint listens on."
  value       = var.port
}

output "replication_group_id" {
  description = "ID of the replication group."
  value       = aws_elasticache_replication_group.this.id
}
