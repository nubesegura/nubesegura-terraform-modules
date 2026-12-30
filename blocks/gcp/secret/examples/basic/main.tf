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

variable "app_key" {
  type        = string
  description = "Value of the secret, for example from an environment variable of the pipeline."
  sensitive   = true
  ephemeral   = true
}

module "secret" {
  source = "../../"

  context    = "demo"
  env_type   = "dev"
  descriptor = "app"
  location   = "us-central1"

  secret_value         = var.app_key
  secret_value_version = 1

  accessors = {
    app = "serviceAccount:sa-demo-app-dev@demo-project.iam.gserviceaccount.com"
  }
}

# Created empty: its owner writes the value outside Terraform.
module "empty_secret" {
  source = "../../"

  context    = "demo"
  env_type   = "dev"
  descriptor = "partner-key"
  location   = "us-central1"
}
