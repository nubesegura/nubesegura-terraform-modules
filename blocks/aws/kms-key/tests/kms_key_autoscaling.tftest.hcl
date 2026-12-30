# The two Auto Scaling statements, their refusals, and the data and secrets keys of an EKS platform.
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
  context                        = "demo"
  region_code                    = "useast2"
  env_type                       = "dev"
  description                    = "Data key of demo"
  deletion_window_days           = 7
  via_services                   = ["sns", "sqs", "ec2", "codebuild", "s3"]
  service_producers              = ["events.amazonaws.com", "cloudwatch.amazonaws.com"]
  allow_autoscaling_node_volumes = true
}

run "data_key" {
  command = plan

  variables {
    restrict_to_caller_account = true
    grant_via_services         = ["ec2"]
    log_group_arn_patterns     = ["arn:aws:logs:us-east-2:000000000000:log-group:/aws/eks/eksc-useast2-demo-dev/cluster"]
  }

  assert {
    condition = [for s in jsondecode(aws_kms_key.this.policy).Statement : s.Sid] == [
      "KeyAdministration", "KeyUsageByAccountPrincipals", "KeyGrantsForAwsResources", "AwsServiceProducers",
      "CloudWatchLogsService", "AutoScalingNodeVolumes", "AutoScalingNodeVolumeGrants",
    ]
    error_message = "the two statements follow the log statement"
  }
  assert {
    condition = jsondecode(aws_kms_key.this.policy).Statement[5] == {
      Sid       = "AutoScalingNodeVolumes"
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::000000000000:role/aws-service-role/autoscaling.amazonaws.com/AWSServiceRoleForAutoScaling" }
      Action    = ["kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:DescribeKey"]
      Resource  = "*"
      Condition = { StringEquals = { "kms:CallerAccount" = "000000000000", "kms:ViaService" = "ec2.us-east-2.amazonaws.com" } }
    }
    error_message = "data use statement"
  }
  assert {
    condition = jsondecode(aws_kms_key.this.policy).Statement[6] == {
      Sid       = "AutoScalingNodeVolumeGrants"
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::000000000000:role/aws-service-role/autoscaling.amazonaws.com/AWSServiceRoleForAutoScaling" }
      Action    = "kms:CreateGrant"
      Resource  = "*"
      Condition = {
        StringEquals = { "kms:CallerAccount" = "000000000000", "kms:ViaService" = "ec2.us-east-2.amazonaws.com" }
        Bool         = { "kms:GrantIsForAWSResource" = "true" }
      }
    }
    error_message = "grant statement"
  }
}

run "secrets_key" {
  command = plan

  variables {
    allow_autoscaling_node_volumes = false
    via_services                   = []
    service_producers              = []
    custom_statements = [{
      sid       = "ClusterSecretsUse"
      actions   = ["kms:Encrypt", "kms:Decrypt", "kms:DescribeKey"]
      condition = { ArnEquals = { "aws:PrincipalArn" = ["arn:aws:iam::000000000000:role/iamr-useast2-demo-cluster-dev"] } }
    }]
  }

  assert {
    condition     = [for s in jsondecode(aws_kms_key.this.policy).Statement : s.Sid] == ["KeyAdministration", "ClusterSecretsUse"]
    error_message = "administration and the cluster role only"
  }
  assert {
    condition = jsondecode(aws_kms_key.this.policy).Statement[1] == {
      Sid       = "ClusterSecretsUse"
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::000000000000:root" }
      Action    = ["kms:Encrypt", "kms:Decrypt", "kms:DescribeKey"]
      Resource  = "*"
      Condition = { ArnEquals = { "aws:PrincipalArn" = "arn:aws:iam::000000000000:role/iamr-useast2-demo-cluster-dev" } }
    }
    error_message = "secrets use by the cluster role"
  }
}

run "covering_pattern_and_ec2_grants_are_accepted" {
  command = plan

  variables {
    deny_direct_grants              = true
    deny_grants_by_other_principals = true
    grant_principal_arn_patterns    = ["arn:aws:iam::000000000000:role/aws-service-role/*"]
  }

  assert {
    condition     = strcontains(aws_kms_key.this.policy, "AutoScalingNodeVolumeGrants")
    error_message = "accepted"
  }
}

run "no_ec2_grant_service_is_refused" {
  command = plan

  variables {
    deny_direct_grants = true
    grant_via_services = ["s3"]
  }

  expect_failures = [var.allow_autoscaling_node_volumes]
}

run "no_covering_pattern_is_refused" {
  command = plan

  variables {
    deny_grants_by_other_principals = true
    grant_principal_arn_patterns    = ["arn:aws:iam::000000000000:role/iamr-*"]
  }

  expect_failures = [var.allow_autoscaling_node_volumes]
}

run "reserved_sid_in_account_statements_is_refused" {
  command = plan

  variables {
    account_statements = [{ sid = "AutoScalingNodeVolumes", actions = ["kms:Decrypt"], condition = { StringEquals = { "kms:ViaService" = ["ec2.us-east-2.amazonaws.com"] } } }]
  }

  expect_failures = [var.account_statements]
}

run "reserved_sid_in_custom_statements_is_refused" {
  command = plan

  variables {
    via_services      = []
    custom_statements = [{ sid = "AutoScalingNodeVolumeGrants", actions = ["kms:Decrypt"], condition = { StringEquals = { "kms:ViaService" = ["ec2.us-east-2.amazonaws.com"] } } }]
  }

  expect_failures = [var.custom_statements]
}
