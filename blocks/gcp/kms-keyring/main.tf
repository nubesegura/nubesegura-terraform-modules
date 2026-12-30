locals {
  key_ring_name = join("-", compact(["kr", var.region_code, var.context, var.descriptor, var.env_type]))

  users = merge([for name, key in var.keys : {
    for label, member in key.encrypter_decrypters : "${name}/${label}" => { key = name, member = member }
  }]...)
}

# Google Cloud never deletes a key ring, so its name cannot be used again in the project.
resource "google_kms_key_ring" "this" {
  name     = local.key_ring_name
  location = var.location

  lifecycle {
    prevent_destroy = true
  }
}

# deletion_policy also stops the removal of a key from the configuration, which prevent_destroy does not.
resource "google_kms_crypto_key" "this" {
  for_each = var.keys

  name                       = each.key
  key_ring                   = google_kms_key_ring.this.id
  purpose                    = "ENCRYPT_DECRYPT"
  rotation_period            = "${each.value.rotation_days * 86400}s"
  destroy_scheduled_duration = "2592000s"
  deletion_policy            = "PREVENT"

  version_template {
    algorithm        = "GOOGLE_SYMMETRIC_ENCRYPTION"
    protection_level = each.value.protection_level
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_kms_crypto_key_iam_member" "encrypter_decrypter" {
  for_each = local.users

  crypto_key_id = google_kms_crypto_key.this[each.value.key].id
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = each.value.member
}

resource "google_kms_key_ring_iam_member" "admin" {
  for_each = var.admins

  key_ring_id = google_kms_key_ring.this.id
  role        = "roles/cloudkms.admin"
  member      = each.value
}
