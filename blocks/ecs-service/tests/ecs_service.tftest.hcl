mock_provider "aws" {}

variables {
  context             = "demo"
  region_code         = "useast2"
  env_type            = "dev"
  descriptor          = "ecs-add"
  cluster_arn         = "arn:aws:ecs:us-east-2:000000000000:cluster/ecsc-useast2-demo-app-dev"
  task_definition_arn = "arn:aws:ecs:us-east-2:000000000000:task-definition/ecst-useast2-demo-ecs-add-dev:1"
  desired_count       = 1
  subnet_ids          = ["subnet-00000000000000000", "subnet-11111111111111111"]
  security_group_ids  = ["sg-00000000000000000"]
}

run "safe_defaults_with_required_inputs_only" {
  command = apply

  assert {
    condition     = aws_ecs_service.this.name == "ecss-useast2-demo-ecs-add-dev" && one(aws_ecs_service.this.capacity_provider_strategy).capacity_provider == "FARGATE" && !one(aws_ecs_service.this.network_configuration).assign_public_ip
    error_message = "one Fargate service without a public address"
  }
  assert {
    condition     = aws_ecs_service.this.desired_count == 1
    error_message = "the number of tasks of the caller"
  }
  assert {
    condition     = one(aws_ecs_service.this.deployment_circuit_breaker).enable && one(aws_ecs_service.this.deployment_circuit_breaker).rollback && aws_ecs_service.this.deployment_minimum_healthy_percent == 100 && aws_ecs_service.this.deployment_maximum_percent == 200
    error_message = "circuit breaker with rollback, 100 and 200 percent"
  }
  assert {
    condition     = length(aws_ecs_service.this.load_balancer) == 0 && aws_ecs_service.this.health_check_grace_period_seconds == null
    error_message = "no load balancer and no grace period"
  }
  assert {
    condition     = aws_ecs_service.this.propagate_tags == "SERVICE" && aws_ecs_service.this.enable_ecs_managed_tags
    error_message = "service and managed tags on the tasks"
  }
  assert {
    condition     = aws_ecs_service.this.wait_for_steady_state
    error_message = "the apply waits"
  }
}

run "behind_a_target_group" {
  command = apply

  variables {
    load_balancer = {
      target_group_arn = "arn:aws:elasticloadbalancing:us-east-2:000000000000:targetgroup/tg-useast2-demo-ecs-add-dev/0000000000000000"
      container_name   = "add"
      container_port   = 8443
    }
  }

  assert {
    condition     = one(aws_ecs_service.this.load_balancer).container_name == "add" && one(aws_ecs_service.this.load_balancer).container_port == 8443 && aws_ecs_service.this.health_check_grace_period_seconds == 60
    error_message = "registered in the target group with 60 seconds of grace"
  }
}

run "wait_turned_off" {
  command = apply

  variables {
    wait_for_steady_state = false
  }

  assert {
    condition     = !aws_ecs_service.this.wait_for_steady_state
    error_message = "the switch turns the wait off"
  }
}

run "task_definition_without_revision_is_refused" {
  command = plan

  variables {
    task_definition_arn = "arn:aws:ecs:us-east-2:000000000000:task-definition/ecst-useast2-demo-ecs-add-dev"
  }

  expect_failures = [var.task_definition_arn]
}

run "null_does_not_turn_the_wait_off" {
  command = plan

  variables {
    wait_for_steady_state = null
  }

  assert {
    condition     = aws_ecs_service.this.wait_for_steady_state
    error_message = "null keeps the default"
  }
}
