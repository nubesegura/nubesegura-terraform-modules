data "aws_partition" "current" {}

data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

locals {
  api_name            = "gql-${var.region_code}-${var.context}-${var.descriptor}-${var.env_type}"
  logs_role_segments  = "${var.region_code}-${var.context}-${coalesce(var.logs_role_descriptor, "${var.descriptor}-gql-logs")}-${var.env_type}"
  ds_role_segments    = "${var.region_code}-${var.context}-${coalesce(var.data_source_role_descriptor, "${var.descriptor}-gql-ds")}-${var.env_type}"
  has_data_sources    = length(var.lambda_data_sources) + length(var.dynamodb_data_sources) > 0
  boundary_policy_arn = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:policy/${var.permissions_boundary_name}"
  trust_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "appsync.${data.aws_partition.current.dns_suffix}" }
      Action    = "sts:AssumeRole"
      Condition = { StringEquals = { "aws:SourceAccount" = data.aws_caller_identity.current.account_id } }
    }]
  })
  client_id_regex = "^(${join("|", var.cognito.allowed_client_ids)})$"

  # IAM keeps one value as a string and several as a list.
  data_source_statements = [for s in var.data_source_statements : merge(
    {
      Sid      = s.sid
      Effect   = "Allow"
      Action   = { one = try(s.actions[0], null), many = s.actions }[length(s.actions) == 1 ? "one" : "many"]
      Resource = { one = try(s.resources[0], null), many = s.resources }[length(s.resources) == 1 ? "one" : "many"]
    },
    length(s.condition) == 0 ? {} : {
      Condition = { for operator, pairs in s.condition : operator => { for key, values in pairs : key => { one = try(values[0], null), many = values }[length(values) == 1 ? "one" : "many"] } }
    }
  )]
}

resource "aws_iam_role" "logs" {
  name                 = "iamr-${local.logs_role_segments}"
  description          = "Lets the GraphQL API write its own log group"
  max_session_duration = 3600
  permissions_boundary = local.boundary_policy_arn
  assume_role_policy   = local.trust_policy
}

resource "aws_iam_role" "data_source" {
  count = local.has_data_sources ? 1 : 0

  name                 = "iamr-${local.ds_role_segments}"
  description          = "Lets the GraphQL API reach its data sources"
  max_session_duration = 3600
  permissions_boundary = local.boundary_policy_arn
  assume_role_policy   = local.trust_policy
}

resource "aws_iam_role_policy" "data_source" {
  count = local.has_data_sources ? 1 : 0

  name = "iamp-${local.ds_role_segments}"
  role = aws_iam_role.data_source[0].id

  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = local.data_source_statements
  })
}

resource "aws_appsync_graphql_api" "this" {
  name                 = local.api_name
  authentication_type  = "AMAZON_COGNITO_USER_POOLS"
  schema               = var.schema
  xray_enabled         = var.tracing
  introspection_config = var.introspection ? "ENABLED" : "DISABLED"
  query_depth_limit    = var.query_depth_limit
  resolver_count_limit = var.resolver_count_limit

  user_pool_config {
    user_pool_id        = var.cognito.user_pool_id
    aws_region          = data.aws_region.current.region
    default_action      = "ALLOW"
    app_id_client_regex = local.client_id_regex
  }

  log_config {
    cloudwatch_logs_role_arn = aws_iam_role.logs.arn
    field_log_level          = "ERROR"
    exclude_verbose_content  = true
  }
}

# The group is named after the API and created here, so the service never creates one without key and retention.
resource "aws_cloudwatch_log_group" "this" {
  name              = "/aws/appsync/apis/${aws_appsync_graphql_api.this.id}"
  kms_key_id        = var.kms_key_arn
  retention_in_days = var.log_retention_days
}

resource "aws_iam_role_policy" "logs" {
  name = "iamp-${local.logs_role_segments}"
  role = aws_iam_role.logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "WriteOwnLogGroup"
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.this.arn}:*"
      },
      {
        Sid       = "UseKeyThroughLogs"
        Effect    = "Allow"
        Action    = ["kms:Encrypt", "kms:Decrypt", "kms:GenerateDataKey*"]
        Resource  = var.kms_key_arn
        Condition = { StringEquals = { "kms:ViaService" = "logs.${data.aws_region.current.region}.${data.aws_partition.current.dns_suffix}" } }
      },
    ]
  })
}

resource "aws_appsync_datasource" "lambda" {
  for_each = var.lambda_data_sources

  api_id           = aws_appsync_graphql_api.this.id
  name             = each.key
  type             = "AWS_LAMBDA"
  service_role_arn = aws_iam_role.data_source[0].arn

  lambda_config {
    function_arn = each.value.function_arn
  }

  depends_on = [aws_iam_role_policy.data_source, aws_iam_role_policy.logs]
}

resource "aws_appsync_datasource" "dynamodb" {
  for_each = var.dynamodb_data_sources

  api_id           = aws_appsync_graphql_api.this.id
  name             = each.key
  type             = "AMAZON_DYNAMODB"
  service_role_arn = aws_iam_role.data_source[0].arn

  dynamodb_config {
    table_name = each.value.table_name
  }

  depends_on = [aws_iam_role_policy.data_source, aws_iam_role_policy.logs]
}

resource "aws_appsync_resolver" "this" {
  for_each = var.resolvers

  api_id      = aws_appsync_graphql_api.this.id
  type        = each.value.type
  field       = each.value.field
  kind        = "UNIT"
  data_source = contains(keys(var.lambda_data_sources), each.value.data_source) ? aws_appsync_datasource.lambda[each.value.data_source].name : aws_appsync_datasource.dynamodb[each.value.data_source].name
  code        = each.value.code

  dynamic "runtime" {
    for_each = each.value.code == null ? [] : ["APPSYNC_JS"]

    content {
      name            = runtime.value
      runtime_version = "1.0.0"
    }
  }
}
