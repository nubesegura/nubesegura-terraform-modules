terraform {
  required_version = "~> 1.16"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 8.0.0, < 9.0.0"
    }
  }
}

provider "google" {
  project = "demo-project"
  region  = "us-central1"

  default_labels = {
    team-owner   = "demo-team"
    project-name = "demo"
    app-name     = "demo"
    repo-name    = "demo-repository"
    env-type     = "dev"
  }
}

module "worker" {
  source = "../../"

  context     = "demo"
  env_type    = "dev"
  descriptor  = "worker"
  description = "Runs the worker of demo"

  iam_members = {
    kubernetes = {
      role   = "roles/iam.workloadIdentityUser"
      member = "serviceAccount:demo-project.svc.id.goog[demo/worker]"
    }
  }
}
