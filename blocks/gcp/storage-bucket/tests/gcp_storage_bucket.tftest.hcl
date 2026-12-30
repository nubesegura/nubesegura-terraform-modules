mock_provider "google" {}

variables {
  context        = "demo"
  region_code    = "uscentral1"
  env_type       = "dev"
  descriptor     = "uploads"
  project_number = "000000000000"
  location       = "us-central1"
}

run "defaults" {
  command = plan

  assert {
    condition     = google_storage_bucket.this.name == "bckt-uscentral1-demo-uploads-000000000000-dev" && google_storage_bucket.this.location == "us-central1"
    error_message = "name by formula and region of the caller"
  }
  assert {
    condition     = google_storage_bucket.this.public_access_prevention == "enforced" && google_storage_bucket.this.uniform_bucket_level_access
    error_message = "never public, access only through IAM"
  }
  assert {
    condition     = one(google_storage_bucket.this.versioning).enabled && one(google_storage_bucket.this.soft_delete_policy).retention_duration_seconds == 2592000
    error_message = "versions and 30 days of recovery"
  }
  assert {
    condition     = google_storage_bucket.this.deletion_policy == "PREVENT" && google_storage_bucket.this.force_destroy == false
    error_message = "protected against deletion"
  }
  assert {
    condition     = length(google_storage_bucket.this.lifecycle_rule) == 2 && one(google_storage_bucket.this.lifecycle_rule[0].action).type == "AbortIncompleteMultipartUpload" && one(google_storage_bucket.this.lifecycle_rule[1].condition).days_since_noncurrent_time == 90 && one(google_storage_bucket.this.lifecycle_rule[1].condition).with_state == "ARCHIVED"
    error_message = "only unfinished uploads and old versions expire"
  }
  assert {
    condition     = length(google_storage_bucket.this.encryption) == 0 && length(google_storage_bucket_iam_member.this) == 0
    error_message = "key managed by Google and no grants unless asked"
  }
}

run "key_retention_and_grants" {
  command = plan

  variables {
    kms_key_id                         = "projects/demo-project/locations/us-central1/keyRings/kr-uscentral1-demo-dev/cryptoKeys/data"
    soft_delete_days                   = 7
    noncurrent_version_expiration_days = null
    object_expirations                 = [{ days = 30, prefixes = ["processed/"] }]
    iam_members = {
      writer = {
        role          = "roles/storage.objectUser"
        member        = "serviceAccount:sa-demo-writer-dev@demo-project.iam.gserviceaccount.com"
        object_prefix = "incoming/"
      }
      list = {
        role   = "projects/demo-project/roles/objectLister"
        member = "serviceAccount:sa-demo-writer-dev@demo-project.iam.gserviceaccount.com"
      }
    }
  }

  assert {
    condition     = one(google_storage_bucket.this.encryption).default_kms_key_name == var.kms_key_id && one(google_storage_bucket.this.soft_delete_policy).retention_duration_seconds == 604800
    error_message = "caller key and shorter recovery"
  }
  assert {
    condition     = length(google_storage_bucket.this.lifecycle_rule) == 2 && one(google_storage_bucket.this.lifecycle_rule[1].condition).age == 30 && one(google_storage_bucket.this.lifecycle_rule[1].condition).matches_prefix == tolist(["processed/"]) && one(google_storage_bucket.this.lifecycle_rule[1].condition).with_state == "LIVE"
    error_message = "old versions kept, current objects of the prefix expire"
  }
  assert {
    condition     = one(google_storage_bucket_iam_member.this["writer"].condition).expression == "resource.name.startsWith(\"projects/_/buckets/bckt-uscentral1-demo-uploads-000000000000-dev/objects/incoming/\")" && google_storage_bucket_iam_member.this["writer"].role == "roles/storage.objectUser" && google_storage_bucket_iam_member.this["writer"].member == var.iam_members["writer"].member
    error_message = "the grant is limited to its prefix"
  }
  assert {
    condition     = length(google_storage_bucket_iam_member.this["list"].condition) == 0
    error_message = "a grant without prefix has no condition"
  }
}

run "throwaway_environment" {
  command = plan

  variables {
    deletion_protection = false
    force_destroy       = true
  }

  assert {
    condition     = google_storage_bucket.this.deletion_policy == "DELETE" && google_storage_bucket.this.force_destroy
    error_message = "both switches off"
  }
}

run "rejects_force_destroy_with_protection" {
  command = plan

  variables {
    force_destroy = true
  }

  expect_failures = [var.force_destroy]
}

run "rejects_public_member" {
  command = plan

  variables {
    iam_members = { public = { role = "roles/storage.objectViewer", member = "allUsers" } }
  }

  expect_failures = [var.iam_members]
}

run "rejects_prefix_without_slash" {
  command = plan

  variables {
    iam_members = {
      writer = {
        role          = "roles/storage.objectUser"
        member        = "serviceAccount:sa-demo-writer-dev@demo-project.iam.gserviceaccount.com"
        object_prefix = "incoming"
      }
    }
  }

  expect_failures = [var.iam_members]
}

run "rejects_no_soft_delete" {
  command = plan

  variables {
    soft_delete_days = 0
  }

  expect_failures = [var.soft_delete_days]
}

run "rejects_long_name" {
  command = plan

  variables {
    descriptor = "a-descriptor-that-is-far-too-long"
  }

  expect_failures = [google_storage_bucket.this]
}

run "rejects_whole_cluster" {
  command = plan

  variables {
    iam_members = { cluster = { role = "roles/storage.objectViewer", member = "principalSet://iam.googleapis.com/projects/000000000000/locations/global/workloadIdentityPools/demo-project.svc.id.goog/kubernetes.cluster/https://container.googleapis.com/v1/projects/demo-project/locations/us-central1/clusters/demo" } }
  }

  expect_failures = [var.iam_members]
}
