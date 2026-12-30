# Authorization, logs, roles and resolvers.
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "000000000000" }
  }
  mock_data "aws_region" {
    defaults = { region = "us-east-2" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws", dns_suffix = "amazonaws.com" }
  }
}

variables {
  context                   = "demo"
  region_code               = "useast2"
  env_type                  = "dev"
  descriptor                = "live"
  cognito                   = { user_pool_id = "us-east-2_Example00", allowed_client_ids = ["exampleclientid0000000000a"] }
  kms_key_arn               = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  log_retention_days        = 30
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
  schema                    = "type Query { ping: String }"
  query_depth_limit         = 5
  resolver_count_limit      = 10
  tracing                   = true

  lambda_data_sources    = { ds_ping = { function_arn = "arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-ping-dev" } }
  data_source_statements = [{ sid = "InvokePing", actions = ["lambda:InvokeFunction"], resources = ["arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-ping-dev"] }]
  resolvers              = { ping = { type = "Query", field = "ping", data_source = "ds_ping" } }
}

run "secure_defaults" {
  command = apply

  override_resource {
    target = aws_appsync_graphql_api.this
    values = { id = "abc123", uris = { GRAPHQL = "https://g.example.com/graphql", REALTIME = "wss://r.example.com/graphql" } }
  }
  override_resource {
    target = aws_iam_role.logs
    values = { arn = "arn:aws:iam::000000000000:role/iamr-useast2-demo-live-gql-logs-dev" }
  }
  override_resource {
    target = aws_iam_role.data_source
    values = { arn = "arn:aws:iam::000000000000:role/iamr-useast2-demo-live-gql-ds-dev" }
  }
  override_resource {
    target = aws_cloudwatch_log_group.this
    values = { arn = "arn:aws:logs:us-east-2:000000000000:log-group:/aws/appsync/apis/abc123" }
  }

  assert {
    condition     = aws_appsync_graphql_api.this.authentication_type == "AMAZON_COGNITO_USER_POOLS" && aws_appsync_graphql_api.this.introspection_config == "DISABLED" && one(aws_appsync_graphql_api.this.user_pool_config).app_id_client_regex == "^(exampleclientid0000000000a)$"
    error_message = "Cognito only, no introspection, anchored clients"
  }
  assert {
    condition     = one(aws_appsync_graphql_api.this.log_config).field_log_level == "ERROR" && one(aws_appsync_graphql_api.this.log_config).exclude_verbose_content && aws_cloudwatch_log_group.this.kms_key_id == var.kms_key_arn
    error_message = "error logs without bodies, encrypted"
  }
  assert {
    condition     = aws_iam_role.logs.permissions_boundary == "arn:aws:iam::000000000000:policy/iamp-useast2-baseline-boundary-org"
    error_message = "logs role boundary"
  }
  assert {
    condition     = aws_iam_role.data_source[0].name == "iamr-useast2-demo-live-gql-ds-dev" && aws_iam_role.data_source[0].permissions_boundary != null && length(aws_appsync_resolver.this["ping"].runtime) == 0
    error_message = "bounded data source role and direct resolver"
  }
  assert {
    condition     = output.graphql_url == "https://g.example.com/graphql" && output.realtime_url == "wss://r.example.com/graphql"
    error_message = "endpoints"
  }
}

run "rejects_resolver_without_data_source" {
  command = plan

  variables {
    resolvers = { ping = { type = "Query", field = "ping", data_source = "missing" } }
  }

  expect_failures = [var.resolvers]
}
