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

module "bucket" {
  source = "../../"

  context        = "demo"
  region_code    = "uscentral1"
  env_type       = "dev"
  descriptor     = "uploads"
  project_number = "000000000000"
  location       = "us-central1"

  object_expirations = [{ days = 30, prefixes = ["processed/"] }]

  iam_members = {
    writer = {
      role          = "roles/storage.objectUser"
      member        = "serviceAccount:sa-demo-writer-dev@demo-project.iam.gserviceaccount.com"
      object_prefix = "incoming/"
    }
  }
}
