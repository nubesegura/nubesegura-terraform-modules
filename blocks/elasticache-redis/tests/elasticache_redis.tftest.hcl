mock_provider "aws" {}

variables {
  context            = "demo"
  region_code        = "useast2"
  env_type           = "dev"
  descriptor         = "app"
  subnet_ids         = ["subnet-00000000000000000", "subnet-11111111111111111"]
  security_group_ids = ["sg-00000000000000000"]
  engine_version     = "7.1"
  node_type          = "cache.t4g.micro"
  cache_node_count   = 1
  kms_key_arn        = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
}

run "safe_defaults_with_required_inputs_only" {
  command = plan

  assert {
    condition     = aws_elasticache_replication_group.this.replication_group_id == "ecc-useast2-demo-app-dev" && aws_elasticache_subnet_group.this.name == "csng-useast2-demo-app-dev" && aws_elasticache_replication_group.this.engine == "redis"
    error_message = "4.1: names by formula, Redis OSS"
  }
  assert {
    condition     = tobool(aws_elasticache_replication_group.this.at_rest_encryption_enabled) && aws_elasticache_replication_group.this.transit_encryption_enabled && tobool(aws_elasticache_replication_group.this.auto_minor_version_upgrade) && aws_elasticache_replication_group.this.kms_key_id == var.kms_key_arn
    error_message = "4.1: encrypted at rest and in transit, minor upgrades"
  }
  assert {
    condition     = aws_elasticache_replication_group.this.snapshot_retention_limit == 1 && !aws_elasticache_replication_group.this.apply_immediately
    error_message = "4.3: one day of backups, changes in the maintenance window"
  }
  assert {
    condition     = aws_elasticache_replication_group.this.num_cache_clusters == 1 && !aws_elasticache_replication_group.this.automatic_failover_enabled && !aws_elasticache_replication_group.this.multi_az_enabled
    error_message = "4.4: one node, no failover"
  }
}

# The values of the container dev cache: service key, no backups, immediate changes.
run "dev_switches" {
  command = plan

  variables {
    kms_key_arn             = null
    use_service_managed_key = true
    snapshot_retention_days = 0
    apply_immediately       = true
  }

  assert {
    condition     = tobool(aws_elasticache_replication_group.this.at_rest_encryption_enabled) && aws_elasticache_replication_group.this.snapshot_retention_limit == 0 && aws_elasticache_replication_group.this.apply_immediately && aws_elasticache_replication_group.this.port == 6379
    error_message = "4.2 and 4.3: service key accepted, backups off, immediate changes"
  }
}

run "two_nodes_turn_on_failover" {
  command = plan

  variables {
    cache_node_count = 2
  }

  assert {
    condition     = aws_elasticache_replication_group.this.num_cache_clusters == 2 && aws_elasticache_replication_group.this.automatic_failover_enabled && aws_elasticache_replication_group.this.multi_az_enabled
    error_message = "4.4: failover and multi-zone"
  }
}

run "no_key_is_rejected" {
  command = plan

  variables {
    kms_key_arn = null
  }

  expect_failures = [var.kms_key_arn]
}

run "key_alias_is_rejected" {
  command = plan

  variables {
    kms_key_arn = "arn:aws:kms:us-east-2:000000000000:alias/demo"
  }

  expect_failures = [var.kms_key_arn]
}

# An older minor would plan a replacement once the service upgrades it.
run "other_engine_version_is_rejected" {
  command = plan

  variables {
    engine_version = "7.0"
  }

  expect_failures = [var.engine_version]
}
