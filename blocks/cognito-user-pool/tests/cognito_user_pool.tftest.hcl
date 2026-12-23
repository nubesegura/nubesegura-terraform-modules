# Fixed settings, safe defaults and clients without a secret.
mock_provider "aws" {}

variables {
  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
}

run "secure_defaults" {
  command = plan

  variables {
    clients = { web = {}, tool = { descriptor = "cli", access_token_hours = 2, id_token_hours = 3, refresh_token_hours = 48 } }
  }

  assert {
    condition     = aws_cognito_user_pool.this.name == "cgnp-useast2-demo-dev" && aws_cognito_user_pool.this.deletion_protection == "ACTIVE" && aws_cognito_user_pool.this.mfa_configuration == "ON" && one(aws_cognito_user_pool.this.software_token_mfa_configuration).enabled && length(aws_cognito_user_pool.this.username_configuration) == 0
    error_message = "name, protection and MFA by default"
  }
  assert {
    condition     = one(aws_cognito_user_pool.this.admin_create_user_config).allow_admin_create_user_only && one(aws_cognito_user_pool.this.password_policy).minimum_length == 12 && one(aws_cognito_user_pool.this.password_policy).require_symbols
    error_message = "administrator creates users, strong passwords"
  }
  assert {
    condition     = aws_cognito_user_pool_client.this["web"].name == "cgnc-useast2-demo-dev" && aws_cognito_user_pool_client.this["tool"].name == "cgnc-useast2-demo-cli-dev" && alltrue([for c in aws_cognito_user_pool_client.this : c.generate_secret == null && c.enable_token_revocation && c.prevent_user_existence_errors == "ENABLED"])
    error_message = "client names, no secret, revocation and no user enumeration"
  }
  assert {
    condition     = one(aws_cognito_user_pool.this.password_policy).require_lowercase && one(aws_cognito_user_pool.this.password_policy).require_uppercase && one(aws_cognito_user_pool.this.password_policy).require_numbers && one(aws_cognito_user_pool.this.password_policy).temporary_password_validity_days == 7
    error_message = "character classes and temporary password lifetime"
  }
  assert {
    condition     = one(one(aws_cognito_user_pool.this.account_recovery_setting).recovery_mechanism).name == "admin_only"
    error_message = "recovery by an administrator only"
  }
  assert {
    condition     = alltrue([for c in aws_cognito_user_pool_client.this : one(c.token_validity_units).access_token == "hours" && one(c.token_validity_units).id_token == "hours" && one(c.token_validity_units).refresh_token == "hours" && c.allowed_oauth_flows_user_pool_client == false])
    error_message = "token lifetimes in hours, no OAuth flow"
  }
  assert {
    condition     = aws_cognito_user_pool_client.this["web"].access_token_validity == 1 && aws_cognito_user_pool_client.this["web"].id_token_validity == 1 && aws_cognito_user_pool_client.this["web"].refresh_token_validity == 24 && aws_cognito_user_pool_client.this["tool"].access_token_validity == 2 && aws_cognito_user_pool_client.this["tool"].id_token_validity == 3 && aws_cognito_user_pool_client.this["tool"].refresh_token_validity == 48
    error_message = "default and requested token lifetimes"
  }
}

run "relaxed_values" {
  command = plan

  variables {
    descriptor          = "staff"
    deletion_protection = false
    mfa_configuration   = "OFF"
  }

  assert {
    condition     = aws_cognito_user_pool.this.name == "cgnp-useast2-demo-staff-dev" && aws_cognito_user_pool.this.deletion_protection == "INACTIVE" && length(aws_cognito_user_pool.this.software_token_mfa_configuration) == 0
    error_message = "explicit relaxations"
  }
}

run "rejects_two_clients_without_descriptor" {
  command = plan

  variables {
    clients = { a = {}, b = {} }
  }

  expect_failures = [var.clients]
}
