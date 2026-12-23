terraform {
  required_version = "~> 1.16"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.37.0, < 7.0.0"
    }
  }
}

provider "aws" {
  region = "us-east-2"

  default_tags {
    tags = {
      team-owner   = "demo-team"
      project-name = "demo"
      app-name     = "demo"
      repo-name    = "demo-repository"
      env-type     = "dev"
    }
  }
}

module "cloudwatch_alarm" {
  source = "../../"

  context           = "demo"
  region_code       = "useast2"
  env_type          = "dev"
  alarm_action_arns = ["arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alarms-dev"]

  alarms = {
    queue_age = {
      descriptor          = "queue-age"
      description         = "The oldest message is at least 10 minutes old."
      comparison_operator = "GreaterThanOrEqualToThreshold"
      threshold           = 600
      evaluation_periods  = 1
      treat_missing_data  = "notBreaching"
      metric = {
        namespace   = "AWS/SQS"
        metric_name = "ApproximateAgeOfOldestMessage"
        statistic   = "Maximum"
        period      = 300
        dimensions  = { QueueName = "sqs-useast2-demo-jobs-dev" }
      }
    }
  }
}
