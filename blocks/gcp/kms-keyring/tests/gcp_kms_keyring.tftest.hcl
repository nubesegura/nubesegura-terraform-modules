mock_provider "google" {}

variables {
  context     = "demo"
  region_code = "uscentral1"
  env_type    = "dev"
  location    = "us-central1"
  keys        = { data = {} }
}

run "defaults" {
  command = plan

  assert {
    condition     = google_kms_key_ring.this.name == "kr-uscentral1-demo-dev" && google_kms_key_ring.this.location == "us-central1" && google_kms_crypto_key.this["data"].name == "data"
    error_message = "names by formula and region of the caller"
  }
  assert {
    condition     = google_kms_crypto_key.this["data"].rotation_period == "7776000s" && google_kms_crypto_key.this["data"].destroy_scheduled_duration == "2592000s"
    error_message = "rotation every 90 days and 30 days before a version is destroyed"
  }
  assert {
    condition     = google_kms_crypto_key.this["data"].deletion_policy == "PREVENT" && google_kms_crypto_key.this["data"].purpose == "ENCRYPT_DECRYPT"
    error_message = "a key cannot be deleted"
  }
  assert {
    condition     = length(google_kms_crypto_key_iam_member.encrypter_decrypter) == 0 && length(google_kms_key_ring_iam_member.admin) == 0
    error_message = "nobody gets a grant unless asked"
  }
}

run "users_admins_and_options" {
  command = plan

  variables {
    descriptor = "app"
    keys = {
      data = {
        rotation_days    = 30
        protection_level = "HSM"
        encrypter_decrypters = {
          storage = "serviceAccount:service-000000000000@gs-project-accounts.iam.gserviceaccount.com"
        }
      }
      cluster = {}
    }
    admins = { pipeline = "serviceAccount:sa-demo-deploy-dev@demo-project.iam.gserviceaccount.com" }
  }

  assert {
    condition     = google_kms_key_ring.this.name == "kr-uscentral1-demo-app-dev" && google_kms_crypto_key.this["data"].rotation_period == "2592000s" && one(google_kms_crypto_key.this["data"].version_template).protection_level == "HSM"
    error_message = "descriptor, shorter rotation and hardware key"
  }
  assert {
    condition     = keys(google_kms_crypto_key_iam_member.encrypter_decrypter) == ["data/storage"] && google_kms_crypto_key_iam_member.encrypter_decrypter["data/storage"].role == "roles/cloudkms.cryptoKeyEncrypterDecrypter" && google_kms_crypto_key_iam_member.encrypter_decrypter["data/storage"].member == "serviceAccount:service-000000000000@gs-project-accounts.iam.gserviceaccount.com"
    error_message = "one use grant, only on its key"
  }
  assert {
    condition     = google_kms_key_ring_iam_member.admin["pipeline"].role == "roles/cloudkms.admin" && google_kms_key_ring_iam_member.admin["pipeline"].member == var.admins["pipeline"]
    error_message = "administration does not include the use of the keys"
  }
}

run "rejects_slow_rotation" {
  command = plan

  variables {
    keys = { data = { rotation_days = 91 } }
  }

  expect_failures = [var.keys]
}

run "rejects_public_user" {
  command = plan

  variables {
    keys = { data = { encrypter_decrypters = { all = "allAuthenticatedUsers" } } }
  }

  expect_failures = [var.keys]
}

run "rejects_whole_pool_as_admin" {
  command = plan

  variables {
    admins = { pool = "principalSet://iam.googleapis.com/projects/000000000000/locations/global/workloadIdentityPools/demo/*" }
  }

  expect_failures = [var.admins]
}

run "rejects_whole_cluster" {
  command = plan

  variables {
    keys = { data = { encrypter_decrypters = { cluster = "principalSet://iam.googleapis.com/projects/000000000000/locations/global/workloadIdentityPools/demo-project.svc.id.goog/kubernetes.cluster/https://container.googleapis.com/v1/projects/demo-project/locations/us-central1/clusters/demo" } } }
  }

  expect_failures = [var.keys]
}

run "rejects_whole_cluster_as_admin" {
  command = plan

  variables {
    admins = { cluster = "principalSet://iam.googleapis.com/projects/000000000000/locations/global/workloadIdentityPools/demo-project.svc.id.goog/kubernetes.cluster/https://container.googleapis.com/v1/projects/demo-project/locations/us-central1/clusters/demo" }
  }

  expect_failures = [var.admins]
}
