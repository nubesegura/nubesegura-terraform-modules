locals {
  name_parts = compact([var.region_code, var.context, var.descriptor, var.env_type])
  pool_name  = join("-", concat(["cgnp"], local.name_parts))
  # The descriptor of the pool is not part of a client name.
  client_names = { for key, client in var.clients : key => join("-", compact(["cgnc", var.region_code, var.context, client.descriptor, var.env_type])) }
}

resource "aws_cognito_user_pool" "this" {
  name                = local.pool_name
  user_pool_tier      = var.user_pool_tier
  deletion_protection = var.deletion_protection ? "ACTIVE" : "INACTIVE"
  username_attributes = var.username_attributes
  mfa_configuration   = var.mfa_configuration

  # Users are created and recovered by an administrator only.
  admin_create_user_config {
    allow_admin_create_user_only = true
  }

  account_recovery_setting {
    recovery_mechanism {
      name     = "admin_only"
      priority = 1
    }
  }

  password_policy {
    minimum_length                   = var.password_minimum_length
    require_lowercase                = true
    require_uppercase                = true
    require_numbers                  = true
    require_symbols                  = true
    temporary_password_validity_days = 7
  }

  # Authenticator apps only, no SMS.
  dynamic "software_token_mfa_configuration" {
    for_each = var.mfa_configuration == "OFF" ? [] : [true]

    content {
      enabled = software_token_mfa_configuration.value
    }
  }

  dynamic "username_configuration" {
    for_each = var.username_case_sensitive == null ? [] : [var.username_case_sensitive]

    content {
      case_sensitive = username_configuration.value
    }
  }
}

# Public clients only. generate_secret is left unset on purpose: no secret is generated, and writing it would replace an
# imported client, because it is fixed for the life of a client.
resource "aws_cognito_user_pool_client" "this" {
  for_each = var.clients

  name         = local.client_names[each.key]
  user_pool_id = aws_cognito_user_pool.this.id

  explicit_auth_flows                  = each.value.explicit_auth_flows
  allowed_oauth_flows_user_pool_client = false
  enable_token_revocation              = true
  prevent_user_existence_errors        = "ENABLED"

  access_token_validity  = each.value.access_token_hours
  id_token_validity      = each.value.id_token_hours
  refresh_token_validity = each.value.refresh_token_hours

  token_validity_units {
    access_token  = "hours"
    id_token      = "hours"
    refresh_token = "hours"
  }
}
