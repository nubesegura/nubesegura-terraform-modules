output "key_ring_id" {
  description = "Full id of the key ring."
  value       = google_kms_key_ring.this.id
}

output "key_ring_name" {
  description = "Name of the key ring."
  value       = google_kms_key_ring.this.name
}

output "key_ids" {
  description = "Full id of each key by name. It waits for the grants, so a service that uses a key finds its permission ready."
  value       = { for name, key in google_kms_crypto_key.this : name => key.id }

  depends_on = [google_kms_crypto_key_iam_member.encrypter_decrypter]
}
