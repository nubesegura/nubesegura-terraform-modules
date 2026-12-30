mock_provider "aws" {}

variables {
  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "ecs"
}

run "insights_on_by_default" {
  command = apply

  assert {
    condition     = aws_ecs_cluster.this.name == "ecsc-useast2-demo-ecs-dev" && one(aws_ecs_cluster.this.setting).name == "containerInsights" && one(aws_ecs_cluster.this.setting).value == "enabled"
    error_message = "Container Insights on"
  }
  assert {
    condition     = output.cluster_name == "ecsc-useast2-demo-ecs-dev" && output.cluster_arn == aws_ecs_cluster.this.arn
    error_message = "name and ARN are outputs"
  }
}

run "insights_off_for_development" {
  command = plan

  variables {
    container_insights = "disabled"
  }

  assert {
    condition     = one(aws_ecs_cluster.this.setting).value == "disabled"
    error_message = "dev switch"
  }
}

run "unknown_value_is_rejected" {
  command = plan

  variables {
    container_insights = "off"
  }

  expect_failures = [var.container_insights]
}
