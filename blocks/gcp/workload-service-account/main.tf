resource "google_service_account" "this" {
  account_id      = "sa-${var.context}-${var.descriptor}-${var.env_type}"
  display_name    = "sa-${var.context}-${var.descriptor}-${var.env_type}"
  description     = var.description
  deletion_policy = var.deletion_protection ? "PREVENT" : "DELETE"
}

resource "google_service_account_iam_member" "this" {
  for_each = var.iam_members

  service_account_id = google_service_account.this.name
  role               = each.value.role
  member             = each.value.member
}
