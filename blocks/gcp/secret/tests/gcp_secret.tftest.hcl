mock_provider "google" {}

variables {
  context    = "demo"
  env_type   = "dev"
  descriptor = "app"
  location   = "us-central1"
}

run "empty_by_default" {
  command = plan

  assert {
    condition     = google_secret_manager_secret.this.secret_id == "sm-demo-app-dev" && google_secret_manager_secret.this.deletion_protection && google_secret_manager_secret.this.version_destroy_ttl == "604800s"
    error_message = "name by formula, protected, delayed destruction of versions"
  }
  assert {
    condition     = one(one(one(google_secret_manager_secret.this.replication).user_managed).replicas).location == "us-central1" && length(one(one(one(google_secret_manager_secret.this.replication).user_managed).replicas).customer_managed_encryption) == 0
    error_message = "one region, key managed by Google"
  }
  assert {
    condition     = length(google_secret_manager_secret_version.this) == 0 && length(google_secret_manager_secret_iam_member.accessor) == 0
    error_message = "no value and no reader unless asked"
  }
}

run "value_key_and_readers" {
  command = apply

  variables {
    kms_key_id           = "projects/demo-project/locations/us-central1/keyRings/kr-uscentral1-demo-dev/cryptoKeys/data"
    secret_value         = "not-a-real-value"
    secret_value_version = 2
    deletion_protection  = false
    accessors            = { app = "serviceAccount:sa-demo-app-dev@demo-project.iam.gserviceaccount.com" }
  }

  assert {
    condition     = nonsensitive(google_secret_manager_secret_version.this[0].secret_data == null && google_secret_manager_secret_version.this[0].secret_data_wo == null) && google_secret_manager_secret_version.this[0].secret_data_wo_version == "2"
    error_message = "the value is not in the state, only its version"
  }
  assert {
    condition     = one(one(one(one(google_secret_manager_secret.this.replication).user_managed).replicas).customer_managed_encryption).kms_key_name == var.kms_key_id
    error_message = "caller key"
  }
  assert {
    condition     = google_secret_manager_secret_iam_member.accessor["app"].role == "roles/secretmanager.secretAccessor" && google_secret_manager_secret_iam_member.accessor["app"].member == var.accessors["app"]
    error_message = "read access only, on this secret"
  }
  assert {
    condition     = google_secret_manager_secret.this.deletion_protection == false
    error_message = "protection off on request"
  }
}

run "rejects_version_without_value" {
  command = plan

  variables {
    secret_value_version = 1
  }

  expect_failures = [var.secret_value_version]
}

run "rejects_version_zero" {
  command = plan

  variables {
    secret_value         = "not-a-real-value"
    secret_value_version = 0
  }

  expect_failures = [var.secret_value_version]
}

run "rejects_public_reader" {
  command = plan

  variables {
    accessors = { all = "allUsers" }
  }

  expect_failures = [var.accessors]
}

run "rejects_whole_cluster" {
  command = plan

  variables {
    accessors = { cluster = "principalSet://iam.googleapis.com/projects/000000000000/locations/global/workloadIdentityPools/demo-project.svc.id.goog/kubernetes.cluster/https://container.googleapis.com/v1/projects/demo-project/locations/us-central1/clusters/demo" }
  }

  expect_failures = [var.accessors]
}
