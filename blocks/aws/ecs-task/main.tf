data "aws_partition" "current" {}

data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

locals {
  partition  = data.aws_partition.current.partition
  region     = data.aws_region.current.region
  account_id = data.aws_caller_identity.current.account_id

  name_segments  = "${var.region_code}-${var.context}-${var.descriptor}"
  family         = "ecst-${local.name_segments}-${var.env_type}"
  log_group_name = "lg-${local.name_segments}-${var.env_type}"
  # The boundary is never created here (account baseline); its ARN is built from the name.
  boundary_policy_arn = "arn:${local.partition}:iam::${local.account_id}:policy/${var.permissions_boundary_name}"

  trust_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
      Action    = "sts:AssumeRole"
      Condition = {
        StringEquals = { "aws:SourceAccount" = local.account_id }
        ArnLike      = { "aws:SourceArn" = "arn:${local.partition}:ecs:${local.region}:${local.account_id}:*" }
      }
    }]
  })

  task_statements = [for s in var.statements : merge(
    { Sid = s.sid, Effect = "Allow", Action = s.actions, Resource = s.resources },
    length(s.condition) == 0 ? {} : { Condition = s.condition },
  )]

  container = merge(
    {
      name                   = var.container_name
      image                  = var.image
      essential              = true
      privileged             = false
      readonlyRootFilesystem = true
      environment            = [for name, value in var.environment : { name = name, value = value }]
      mountPoints            = [for name, path in var.writable_volumes : { sourceVolume = name, containerPath = path, readOnly = false }]
      # Non-blocking: the application does not stall while the log service is unreachable.
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.this.name
          awslogs-region        = local.region
          awslogs-stream-prefix = var.container_name
          mode                  = "non-blocking"
          max-buffer-size       = "25m"
        }
      }
    },
    var.container_port == null ? {} : { portMappings = [{ containerPort = var.container_port, protocol = "tcp" }] },
  )
}

# No customer managed key on the log group: the service-managed key is enough for these logs.
resource "aws_cloudwatch_log_group" "this" {
  name              = local.log_group_name
  retention_in_days = var.log_retention_days
}

# Pulls the image and writes the task logs, nothing else.
resource "aws_iam_role" "execution" {
  name                 = "iamr-${local.name_segments}-exec-${var.env_type}"
  description          = "Execution role of the ${var.descriptor} task (${var.env_type})"
  max_session_duration = 3600
  permissions_boundary = local.boundary_policy_arn
  assume_role_policy   = local.trust_policy

  lifecycle {
    precondition {
      condition     = length("iamr-${local.name_segments}-exec-${var.env_type}") <= 64
      error_message = "the role name iamr-${local.name_segments}-exec-${var.env_type} is longer than 64 characters: shorten context or descriptor."
    }
  }
}

resource "aws_iam_role_policy" "execution" {
  name = "iamp-${local.name_segments}-exec-${var.env_type}"
  role = aws_iam_role.execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        # This action takes no resource.
        Sid      = "RegistryLogin"
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = ["*"]
      },
      {
        Sid      = "PullImage"
        Effect   = "Allow"
        Action   = ["ecr:BatchCheckLayerAvailability", "ecr:BatchGetImage", "ecr:GetDownloadUrlForLayer"]
        Resource = [var.repository_arn]
      },
      {
        Sid      = "WriteTaskLogs"
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = ["arn:${local.partition}:logs:${local.region}:${local.account_id}:log-group:${local.log_group_name}:*"]
      },
    ]
  })
}

resource "aws_iam_role" "task" {
  name                 = "iamr-${local.name_segments}-task-${var.env_type}"
  description          = "Task role of the ${var.descriptor} task (${var.env_type})"
  max_session_duration = 3600
  permissions_boundary = local.boundary_policy_arn
  assume_role_policy   = local.trust_policy

  lifecycle {
    precondition {
      condition     = length("iamr-${local.name_segments}-task-${var.env_type}") <= 64
      error_message = "the role name iamr-${local.name_segments}-task-${var.env_type} is longer than 64 characters: shorten context or descriptor."
    }
  }
}

resource "aws_iam_role_policy" "task" {
  count = length(var.statements) == 0 ? 0 : 1

  name = "iamp-${local.name_segments}-task-${var.env_type}"
  role = aws_iam_role.task.id

  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = local.task_statements
  })
}

resource "aws_ecs_task_definition" "this" {
  family                   = local.family
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = tostring(var.cpu)
  memory                   = tostring(var.memory_mb)
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn
  container_definitions    = jsonencode([local.container])
  skip_destroy             = var.skip_destroy

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = upper(var.architecture)
  }

  dynamic "volume" {
    for_each = var.writable_volumes

    content {
      name = volume.key
    }
  }

  # A task started from this definition must find its permissions in place.
  depends_on = [aws_iam_role_policy.execution, aws_iam_role_policy.task]
}
