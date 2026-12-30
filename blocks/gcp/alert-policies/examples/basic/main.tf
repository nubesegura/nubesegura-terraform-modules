terraform {
  required_version = "~> 1.16"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 8.0.0, < 9.0.0"
    }
  }
}

locals {
  labels = {
    team-owner   = "demo-team"
    project-name = "demo"
    app-name     = "demo"
    repo-name    = "demo-repository"
    env-type     = "dev"
  }
}

provider "google" {
  project        = "demo-project"
  region         = "us-central1"
  default_labels = local.labels
}

module "alerts" {
  source = "../../"

  context     = "demo"
  region_code = "uscentral1"
  env_type    = "dev"
  user_labels = local.labels

  notification_channels = ["projects/demo-project/notificationChannels/0000000000000000000"]

  alerts = {
    dead-letter = {
      description = "Messages are waiting in the dead-letter subscription. Read one and fix its cause."
      metric = {
        filter             = "resource.type = \"pubsub_subscription\" AND metric.type = \"pubsub.googleapis.com/subscription/num_undelivered_messages\" AND resource.labels.subscription_id = \"sub-demo-dead-letter-dev\""
        comparison         = "COMPARISON_GT"
        threshold          = 0
        per_series_aligner = "ALIGN_MAX"
      }
    }

    replicas = {
      description = "A deployment has no available replica."
      severity    = "CRITICAL"
      promql = {
        query                = "kube_deployment_status_replicas_available{namespace=\"demo\"} < 1"
        duration_seconds     = 300
        allow_missing_metric = true
      }
    }

    account-key = {
      description = "Someone created a service account key. Delete it if it was not planned."
      log = {
        filter = "protoPayload.methodName = \"google.iam.admin.v1.CreateServiceAccountKey\""
      }
    }
  }
}
