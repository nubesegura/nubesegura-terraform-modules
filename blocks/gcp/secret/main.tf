resource "google_secret_manager_secret" "this" {
  secret_id           = "sm-${var.context}-${var.descriptor}-${var.env_type}"
  version_destroy_ttl = "604800s"
  deletion_protection = var.deletion_protection

  # One region, because a regional key cannot encrypt a secret with automatic replication.
  replication {
    user_managed {
      replicas {
        location = var.location

        dynamic "customer_managed_encryption" {
          for_each = var.kms_key_id == null ? [] : [var.kms_key_id]

          content {
            kms_key_name = customer_managed_encryption.value
          }
        }
      }
    }
  }
}

# Managed only while a version is given: an ephemeral value cannot decide how many resources exist.
resource "google_secret_manager_secret_version" "this" {
  count = var.secret_value_version == null ? 0 : 1

  secret                 = google_secret_manager_secret.this.id
  secret_data_wo         = var.secret_value
  secret_data_wo_version = tostring(var.secret_value_version)

  # The new version exists before the previous one is retired, so readers always find a value.
  lifecycle {
    create_before_destroy = true
  }
}

resource "google_secret_manager_secret_iam_member" "accessor" {
  for_each = var.accessors

  secret_id = google_secret_manager_secret.this.id
  role      = "roles/secretmanager.secretAccessor"
  member    = each.value
}
