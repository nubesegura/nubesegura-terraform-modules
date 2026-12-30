mock_provider "aws" {
  mock_resource "aws_db_instance" {
    defaults = {
      master_user_secret = [{
        kms_key_id    = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
        secret_arn    = "arn:aws:secretsmanager:us-east-2:000000000000:secret:rds!db-00000000-1111-2222-3333-444444444444-AbC123"
        secret_status = "active"
      }]
    }
  }
}

variables {
  context              = "demo"
  region_code          = "useast2"
  env_type             = "dev"
  descriptor           = "app"
  subnet_ids           = ["subnet-00000000000000000", "subnet-11111111111111111"]
  security_group_ids   = ["sg-00000000000000000"]
  kms_key_arn          = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  engine_major_version = "17"
  instance_class       = "db.t4g.micro"
  multi_az             = false
  db_name              = "calculator"
  master_username      = "calcadmin"
  master_rotation_days = 3
  log_retention_days   = 14
}

run "safe_defaults_with_required_inputs_only" {
  command = apply

  assert {
    condition     = aws_db_instance.this.identifier == "rds-useast2-demo-app-dev" && aws_db_subnet_group.this.name == "dbsg-useast2-demo-app-dev" && aws_db_parameter_group.this.name == "dbpg-useast2-demo-app-dev"
    error_message = "3.1: names by formula"
  }
  assert {
    condition     = aws_db_parameter_group.this.family == "postgres17" && one(aws_db_parameter_group.this.parameter).name == "rds.force_ssl" && one(aws_db_parameter_group.this.parameter).value == "1" && one(aws_db_parameter_group.this.parameter).apply_method == "pending-reboot"
    error_message = "3.1: TLS required"
  }
  assert {
    condition     = !aws_db_instance.this.publicly_accessible && aws_db_instance.this.storage_type == "gp3" && aws_db_instance.this.storage_encrypted && aws_db_instance.this.kms_key_id == var.kms_key_arn && aws_db_instance.this.auto_minor_version_upgrade && aws_db_instance.this.copy_tags_to_snapshot && aws_db_instance.this.engine_version == "17"
    error_message = "3.1: private, gp3, encrypted, minor upgrades, tags to snapshots"
  }
  assert {
    condition     = aws_db_instance.this.manage_master_user_password && aws_db_instance.this.master_user_secret_kms_key_id == var.kms_key_arn && aws_db_instance.this.password == null && aws_secretsmanager_secret_rotation.master.rotation_rules[0].automatically_after_days == 3 && !aws_secretsmanager_secret_rotation.master.rotate_immediately
    error_message = "3.2: managed master secret, rotated without a function and not at creation"
  }
  assert {
    condition     = aws_db_instance.this.deletion_protection && !aws_db_instance.this.skip_final_snapshot && aws_db_instance.this.final_snapshot_identifier == "rds-useast2-demo-app-dev-final" && !aws_db_instance.this.delete_automated_backups && !aws_db_instance.this.apply_immediately && aws_db_instance.this.backup_retention_period == 15
    error_message = "3.3: protected by default"
  }
  assert {
    condition     = [for g in aws_cloudwatch_log_group.engine : g.name] == ["/aws/rds/instance/rds-useast2-demo-app-dev/postgresql", "/aws/rds/instance/rds-useast2-demo-app-dev/upgrade"] && alltrue([for g in aws_cloudwatch_log_group.engine : g.retention_in_days == 14]) && aws_db_instance.this.enabled_cloudwatch_logs_exports == toset(["postgresql", "upgrade"])
    error_message = "3.5: both engine logs exported with retention"
  }
  assert {
    condition     = output.master_secret_name == "rds!db-00000000-1111-2222-3333-444444444444"
    error_message = "3.6: secret name without the random suffix"
  }
}

run "dev_switches" {
  command = apply

  variables {
    deletion_protection      = false
    skip_final_snapshot      = true
    delete_automated_backups = true
    apply_immediately        = true
    backup_retention_days    = 1
    export_engine_logs       = false
  }

  assert {
    condition     = !aws_db_instance.this.deletion_protection && aws_db_instance.this.skip_final_snapshot && aws_db_instance.this.final_snapshot_identifier == null && aws_db_instance.this.delete_automated_backups && aws_db_instance.this.apply_immediately && aws_db_instance.this.backup_retention_period == 1
    error_message = "3.4: each dev switch"
  }
  assert {
    condition     = length(aws_cloudwatch_log_group.engine) == 0 && length(aws_db_instance.this.enabled_cloudwatch_logs_exports) == 0
    error_message = "3.5: export turned off"
  }
}

run "no_backups_and_default_master_user_are_rejected" {
  command = plan

  variables {
    backup_retention_days = 0
    master_username       = "postgres"
  }

  expect_failures = [var.backup_retention_days, var.master_username]
}

run "key_alias_is_rejected" {
  command = plan

  variables {
    kms_key_arn = "arn:aws:kms:us-east-2:000000000000:alias/demo"
  }

  expect_failures = [var.kms_key_arn]
}
