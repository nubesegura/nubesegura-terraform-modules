mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "000000000000" }
  }
  mock_data "aws_region" {
    defaults = { region = "us-east-2" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::000000000000:role/mock" }
  }
}

# A service task.
variables {
  context                   = "demo"
  region_code               = "useast2"
  env_type                  = "dev"
  descriptor                = "ecs-add"
  container_name            = "add"
  image                     = "000000000000.dkr.ecr.us-east-2.amazonaws.com/ecr-useast2-demo-ecs-add-dev:0123abc"
  repository_arn            = "arn:aws:ecr:us-east-2:000000000000:repository/ecr-useast2-demo-ecs-add-dev"
  cpu                       = 256
  memory_mb                 = 512
  container_port            = 8443
  writable_volumes          = { tmp = "/tmp" }
  environment               = { SERVICE_NAME = "add", APP_SECRET_ARN = "arn:aws:secretsmanager:us-east-2:000000000000:secret:app" }
  log_retention_days        = 14
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
  statements = [
    { sid = "ReadApplicationSecret", actions = ["secretsmanager:GetSecretValue"], resources = ["arn:aws:secretsmanager:us-east-2:000000000000:secret:app"] },
    {
      sid       = "DecryptSecretWithEnvironmentKey"
      actions   = ["kms:Decrypt"]
      resources = ["arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"]
      condition = { StringEquals = { "kms:ViaService" = ["secretsmanager.us-east-2.amazonaws.com"] } }
    },
  ]
}

run "add_service_task" {
  command = apply

  assert {
    condition     = aws_ecs_task_definition.this.family == "ecst-useast2-demo-ecs-add-dev" && aws_ecs_task_definition.this.requires_compatibilities == toset(["FARGATE"]) && aws_ecs_task_definition.this.network_mode == "awsvpc" && one(aws_ecs_task_definition.this.runtime_platform).cpu_architecture == "ARM64" && aws_cloudwatch_log_group.this.name == "lg-useast2-demo-ecs-add-dev" && aws_cloudwatch_log_group.this.retention_in_days == 14
    error_message = "one ARM64 Fargate definition with its log group"
  }
  assert {
    condition     = length(jsondecode(aws_ecs_task_definition.this.container_definitions)) == 1 && jsondecode(aws_ecs_task_definition.this.container_definitions)[0].name == "add" && !jsondecode(aws_ecs_task_definition.this.container_definitions)[0].privileged && jsondecode(aws_ecs_task_definition.this.container_definitions)[0].readonlyRootFilesystem && jsondecode(aws_ecs_task_definition.this.container_definitions)[0].mountPoints[0].containerPath == "/tmp" && one(aws_ecs_task_definition.this.volume).name == "tmp" && jsondecode(aws_ecs_task_definition.this.container_definitions)[0].portMappings[0].containerPort == 8443
    error_message = "not privileged, read-only root, /tmp as the writable volume"
  }
  assert {
    condition = alltrue([for r in [aws_iam_role.execution, aws_iam_role.task] :
      r.permissions_boundary == "arn:aws:iam::000000000000:policy/iamp-useast2-baseline-boundary-org" &&
      jsondecode(r.assume_role_policy).Statement[0].Principal.Service == "ecs-tasks.amazonaws.com" &&
      jsondecode(r.assume_role_policy).Statement[0].Condition.StringEquals["aws:SourceAccount"] == "000000000000" &&
      jsondecode(r.assume_role_policy).Statement[0].Condition.ArnLike["aws:SourceArn"] == "arn:aws:ecs:us-east-2:000000000000:*"
    ]) && aws_iam_role.execution.name == "iamr-useast2-demo-ecs-add-exec-dev" && aws_iam_role.task.name == "iamr-useast2-demo-ecs-add-task-dev"
    error_message = "boundary and trust on both roles"
  }
  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.execution.policy).Statement : s.Resource] == [["*"], [var.repository_arn], ["arn:aws:logs:us-east-2:000000000000:log-group:lg-useast2-demo-ecs-add-dev:*"]] && jsondecode(aws_iam_role_policy.execution.policy).Statement[0].Action == ["ecr:GetAuthorizationToken"]
    error_message = "log in, pull from the repository, write the own log group"
  }
  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.task[0].policy).Statement : s.Sid] == ["ReadApplicationSecret", "DecryptSecretWithEnvironmentKey"]
    error_message = "the task role has the statements of the caller only"
  }
  assert {
    condition     = jsondecode(aws_ecs_task_definition.this.container_definitions)[0].logConfiguration.options.mode == "non-blocking" && jsondecode(aws_ecs_task_definition.this.container_definitions)[0].logConfiguration.options["max-buffer-size"] == "25m" && jsondecode(aws_ecs_task_definition.this.container_definitions)[0].logConfiguration.logDriver == "awslogs"
    error_message = "awslogs, non-blocking, 25 MB"
  }
  assert {
    condition     = aws_ecs_task_definition.this.skip_destroy
    error_message = "old revisions stay active"
  }
  assert {
    condition     = output.task_definition_arn == aws_ecs_task_definition.this.arn && output.family == "ecst-useast2-demo-ecs-add-dev" && output.execution_role_arn == aws_iam_role.execution.arn && output.task_role_arn == aws_iam_role.task.arn && output.container_name == "add" && output.log_group_name == "lg-useast2-demo-ecs-add-dev"
    error_message = "outputs"
  }
}

# A migration task: no port, two secrets.
run "migration_task" {
  command = plan

  variables {
    descriptor     = "ecs-migrate"
    container_name = "migrate"
    image          = "000000000000.dkr.ecr.us-east-2.amazonaws.com/ecr-useast2-demo-ecs-migrate-dev:migrate-0123abc"
    repository_arn = "arn:aws:ecr:us-east-2:000000000000:repository/ecr-useast2-demo-ecs-migrate-dev"
    container_port = null
    environment    = { MASTER_SECRET_ARN = "arn:aws:secretsmanager:us-east-2:000000000000:secret:master", APP_SECRET_ARN = "arn:aws:secretsmanager:us-east-2:000000000000:secret:app" }
    statements     = [{ sid = "ReadMasterAndApplicationSecrets", actions = ["secretsmanager:GetSecretValue"], resources = ["arn:aws:secretsmanager:us-east-2:000000000000:secret:master", "arn:aws:secretsmanager:us-east-2:000000000000:secret:app"] }]
  }

  assert {
    condition     = !contains(keys(jsondecode(aws_ecs_task_definition.this.container_definitions)[0]), "portMappings") && length(jsondecode(aws_ecs_task_definition.this.container_definitions)[0].environment) == 2 && length(jsondecode(aws_iam_role_policy.task[0].policy).Statement[0].Resource) == 2 && aws_iam_role.task.name == "iamr-useast2-demo-ecs-migrate-task-dev"
    error_message = "no port, two secret ARNs"
  }
}

# An ingestion task; the task role without statements is covered below.
run "ingest_task" {
  command = plan

  variables {
    descriptor     = "ecs-ingest"
    container_name = "ingest"
    image          = "000000000000.dkr.ecr.us-east-2.amazonaws.com/ecr-useast2-demo-ecs-ingest-dev:0123abc"
    repository_arn = "arn:aws:ecr:us-east-2:000000000000:repository/ecr-useast2-demo-ecs-ingest-dev"
    container_port = null
    environment    = { SERVICE_NAME = "ingest", ALERT_TOPIC_ARN = "arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alerts-dev" }
    statements     = [{ sid = "ReadAndRemoveIncoming", actions = ["s3:GetObject", "s3:DeleteObject"], resources = ["arn:aws:s3:::bckt-demo-ingest/incoming/*"] }]
  }

  assert {
    condition     = aws_ecs_task_definition.this.family == "ecst-useast2-demo-ecs-ingest-dev" && jsondecode(aws_iam_role_policy.task[0].policy).Statement[0].Action == ["s3:GetObject", "s3:DeleteObject"]
    error_message = "ingest task"
  }
}

run "task_role_without_statements_and_without_optional_inputs" {
  command = plan

  variables {
    container_port   = null
    environment      = {}
    writable_volumes = {}
    statements       = []
    architecture     = "x86_64"
    skip_destroy     = false
  }

  assert {
    condition     = length(aws_iam_role_policy.task) == 0 && length(aws_ecs_task_definition.this.volume) == 0 && one(aws_ecs_task_definition.this.runtime_platform).cpu_architecture == "X86_64" && !aws_ecs_task_definition.this.skip_destroy
    error_message = "no task policy by default; switches"
  }
}

run "digest_is_accepted" {
  command = plan

  variables {
    image = "registry.example.com:5000/app@sha256:0000000000000000000000000000000000000000000000000000000000000000"
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.this.container_definitions)[0].image == var.image
    error_message = "digest accepted"
  }
}

run "latest_is_rejected" {
  command = plan

  variables {
    image = "000000000000.dkr.ecr.us-east-2.amazonaws.com/app:latest"
  }

  expect_failures = [var.image]
}

run "image_without_tag_is_rejected" {
  command = plan

  variables {
    image = "registry.example.com:5000/app"
  }

  expect_failures = [var.image]
}

run "role_name_over_64_characters_is_rejected" {
  command = plan

  variables {
    descriptor = "a-descriptor-that-is-much-too-long-for-a-role"
  }

  expect_failures = [aws_iam_role.execution, aws_iam_role.task]
}
