locals {
  suffix = "${var.region_code}-${var.context}-${var.descriptor}-${var.env_type}"
  name   = "ecc-${local.suffix}"

  replicated = var.cache_node_count > 1
}

resource "aws_elasticache_subnet_group" "this" {
  name        = "csng-${local.suffix}"
  description = "Private subnets of ${local.name}"
  subnet_ids  = var.subnet_ids
}

# Without cluster mode: one shard, with the replicas that the node count adds. There is no password: access is
# limited by the security groups, over TLS.
resource "aws_elasticache_replication_group" "this" {
  replication_group_id = local.name
  description          = "Cache ${local.name}"
  engine               = "redis"
  engine_version       = var.engine_version
  node_type            = var.node_type
  port                 = var.port

  num_cache_clusters         = var.cache_node_count
  automatic_failover_enabled = local.replicated
  multi_az_enabled           = local.replicated

  subnet_group_name  = aws_elasticache_subnet_group.this.name
  security_group_ids = var.security_group_ids

  at_rest_encryption_enabled = true
  kms_key_id                 = var.kms_key_arn
  transit_encryption_enabled = true

  auto_minor_version_upgrade = true
  snapshot_retention_limit   = var.snapshot_retention_days
  apply_immediately          = var.apply_immediately

  lifecycle {
    precondition {
      condition     = length(local.name) <= 40
      error_message = "the replication group id is longer than 40 characters: shorten context or descriptor."
    }
  }
}
