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

module "keys" {
  source = "../../"

  context     = "demo"
  region_code = "uscentral1"
  env_type    = "dev"
  location    = "us-central1"

  keys = {
    data = {
      encrypter_decrypters = {
        storage = "serviceAccount:service-000000000000@gs-project-accounts.iam.gserviceaccount.com"
      }
    }
  }
}
