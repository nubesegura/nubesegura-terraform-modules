mock_provider "google" {}

variables {
  context     = "demo"
  env_type    = "dev"
  descriptor  = "worker"
  description = "Runs the worker of demo"
}

run "defaults" {
  command = plan

  assert {
    condition     = google_service_account.this.account_id == "sa-demo-worker-dev" && google_service_account.this.description == var.description
    error_message = "name by formula"
  }
  assert {
    condition     = google_service_account.this.deletion_policy == "PREVENT"
    error_message = "protected against deletion"
  }
  assert {
    condition     = length(google_service_account_iam_member.this) == 0
    error_message = "nobody acts on the account unless asked"
  }
}

run "grants" {
  command = plan

  override_resource {
    target          = google_service_account.this
    override_during = plan
    values          = { name = "projects/demo-project/serviceAccounts/sa-demo-worker-dev@demo-project.iam.gserviceaccount.com" }
  }

  variables {
    iam_members = {
      kubernetes = { role = "roles/iam.workloadIdentityUser", member = "serviceAccount:demo-project.svc.id.goog[demo/worker]" }
      pipeline   = { role = "roles/iam.workloadIdentityUser", member = "principalSet://iam.googleapis.com/projects/000000000000/locations/global/workloadIdentityPools/demo/attribute.deployer/1/dev/refs/heads/develop" }
      cluster    = { role = "roles/iam.serviceAccountUser", member = "serviceAccount:sa-demo-deploy-dev@demo-project.iam.gserviceaccount.com" }
      owner      = { role = "roles/iam.serviceAccountAdmin", member = "serviceAccount:sa-demo-deploy-dev@demo-project.iam.gserviceaccount.com" }
    }
  }

  assert {
    condition     = tomap({ for k, g in google_service_account_iam_member.this : k => "${g.role} ${g.member}" }) == tomap({ for k, g in var.iam_members : k => "${g.role} ${g.member}" })
    error_message = "exactly the grants of the caller"
  }
  assert {
    condition     = alltrue([for g in google_service_account_iam_member.this : endswith(g.service_account_id, "/sa-demo-worker-dev@demo-project.iam.gserviceaccount.com")])
    error_message = "every grant is on this account"
  }
}

run "rejects_token_and_key_roles" {
  command = plan

  variables {
    iam_members = { creator = { role = "roles/iam.serviceAccountKeyAdmin", member = "user:someone@example.com" } }
  }

  expect_failures = [var.iam_members]
}

run "rejects_whole_pool" {
  command = plan

  variables {
    iam_members = { pool = { role = "roles/iam.workloadIdentityUser", member = "principalSet://iam.googleapis.com/projects/000000000000/locations/global/workloadIdentityPools/demo/*" } }
  }

  expect_failures = [var.iam_members]
}

run "rejects_public_member" {
  command = plan

  variables {
    iam_members = { all = { role = "roles/iam.serviceAccountUser", member = "allAuthenticatedUsers" } }
  }

  expect_failures = [var.iam_members]
}

run "rejects_long_name" {
  command = plan

  variables {
    descriptor = "a-name-with-too-many-letters"
  }

  expect_failures = [var.descriptor]
}

run "rejects_whole_cluster" {
  command = plan

  variables {
    iam_members = { cluster = { role = "roles/iam.workloadIdentityUser", member = "principalSet://iam.googleapis.com/projects/000000000000/locations/global/workloadIdentityPools/demo-project.svc.id.goog/kubernetes.cluster/https://container.googleapis.com/v1/projects/demo-project/locations/us-central1/clusters/demo" } }
  }

  expect_failures = [var.iam_members]
}

run "protection_off_on_request" {
  command = plan

  variables {
    deletion_protection = false
  }

  assert {
    condition     = google_service_account.this.deletion_policy == "DELETE"
    error_message = "protection off on request"
  }
}
