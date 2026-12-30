# Role, inline policy and association of one workload, and every input the block refuses.
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "000000000000" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws", dns_suffix = "amazonaws.com" }
  }
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::000000000000:role/iamr-useast2-demo-orders-dev" }
  }
}

variables {
  context                   = "demo"
  region_code               = "useast2"
  env_type                  = "dev"
  descriptor                = "orders"
  cluster_name              = "eks-useast2-demo-dev"
  namespace                 = "shop"
  service_account           = "orders-api"
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
  statements = [
    { sid = "ReadTheSecret", actions = ["secretsmanager:GetSecretValue"], resources = ["arn:aws:secretsmanager:us-east-2:000000000000:secret:sm-useast2-demo-orders-dev-AbCdEf"] },
    {
      sid       = "UseTheKey"
      actions   = ["kms:Decrypt", "kms:GenerateDataKey"]
      resources = ["arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"]
      condition = {
        StringEquals               = { "kms:ViaService" = ["sns.us-east-2.amazonaws.com"] }
        "ForAnyValue:StringEquals" = { "kms:ResourceAliases" = ["alias/kms-useast2-demo-data-dev"] }
      }
    },
  ]
}

run "role_policy_and_association" {
  command = apply

  assert {
    condition     = aws_iam_role.this.name == "iamr-useast2-demo-orders-dev" && aws_iam_role_policy.this.name == "iamp-useast2-demo-orders-dev"
    error_message = "names by formula"
  }
  assert {
    condition     = aws_iam_role.this.permissions_boundary == "arn:aws:iam::000000000000:policy/iamp-useast2-baseline-boundary-org" && aws_iam_role.this.max_session_duration == 3600
    error_message = "boundary of the baseline and one hour sessions"
  }
  assert {
    condition     = aws_iam_role.this.description == "Pod identity role of the orders workload (dev)"
    error_message = "built description"
  }
  assert {
    condition     = length(jsondecode(aws_iam_role.this.assume_role_policy).Statement) == 1 && jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Effect == "Allow"
    error_message = "one trust statement"
  }
  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Principal == { Service = "pods.eks.amazonaws.com" }
    error_message = "trust principal: only EKS Pod Identity"
  }
  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Action == ["sts:AssumeRole", "sts:TagSession"]
    error_message = "trust actions"
  }
  assert {
    condition     = keys(jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition) == ["StringEquals"] && length(jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition.StringEquals) == 4
    error_message = "one StringEquals with four keys"
  }
  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition.StringEquals["aws:SourceAccount"] == "000000000000"
    error_message = "trust condition: this account"
  }
  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition.StringEquals["aws:RequestTag/kubernetes-namespace"] == "shop"
    error_message = "trust condition: namespace"
  }
  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition.StringEquals["aws:RequestTag/kubernetes-service-account"] == "orders-api"
    error_message = "trust condition: service account"
  }
  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition.StringEquals["aws:RequestTag/eks-cluster-name"] == "eks-useast2-demo-dev"
    error_message = "trust condition: cluster"
  }
  assert {
    condition = jsondecode(aws_iam_role_policy.this.policy).Statement == [
      { Sid = "ReadTheSecret", Effect = "Allow", Action = "secretsmanager:GetSecretValue", Resource = "arn:aws:secretsmanager:us-east-2:000000000000:secret:sm-useast2-demo-orders-dev-AbCdEf" },
      {
        Sid      = "UseTheKey"
        Effect   = "Allow"
        Action   = ["kms:Decrypt", "kms:GenerateDataKey"]
        Resource = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
        Condition = {
          StringEquals               = { "kms:ViaService" = "sns.us-east-2.amazonaws.com" }
          "ForAnyValue:StringEquals" = { "kms:ResourceAliases" = "alias/kms-useast2-demo-data-dev" }
        }
      },
    ]
    error_message = "only the given statements, with their conditions"
  }
  assert {
    condition     = aws_eks_pod_identity_association.this.cluster_name == "eks-useast2-demo-dev" && aws_eks_pod_identity_association.this.namespace == "shop" && aws_eks_pod_identity_association.this.service_account == "orders-api"
    error_message = "association of the same cluster, namespace and service account as the trust"
  }
  assert {
    condition     = aws_eks_pod_identity_association.this.role_arn == aws_iam_role.this.arn && aws_eks_pod_identity_association.this.disable_session_tags != true && aws_eks_pod_identity_association.this.target_role_arn == null
    error_message = "the association uses the role, keeps the session tags and chains no role"
  }
  assert {
    condition     = output.role_arn == aws_iam_role.this.arn && output.role_name == "iamr-useast2-demo-orders-dev" && output.effective_settings.role_boundary == aws_iam_role.this.permissions_boundary
    error_message = "outputs"
  }
}

run "given_description" {
  command = plan

  variables {
    description = "Orders API"
  }

  assert {
    condition     = aws_iam_role.this.description == "Orders API"
    error_message = "description of the input"
  }
}

run "role_name_of_64_characters" {
  command = plan

  variables {
    # iamr-useast2-demo- (18) + 42 + -dev (4) = 64
    descriptor = "abcdefghijklmnopqrstu-abcdefghijklmnopqrst"
  }

  assert {
    condition     = length(aws_iam_role.this.name) == 64
    error_message = "64 characters are accepted"
  }
}

run "role_name_over_64_characters_is_refused" {
  command = plan

  variables {
    descriptor = "abcdefghijklmnopqrstu-abcdefghijklmnopqrstu"
  }

  expect_failures = [aws_iam_role.this]
}

run "wildcard_cluster_name_is_refused" {
  command = plan

  variables {
    cluster_name = "eks-*"
  }

  expect_failures = [var.cluster_name]
}

run "wildcard_namespace_is_refused" {
  command = plan

  variables {
    namespace = "*"
  }

  expect_failures = [var.namespace]
}

run "wildcard_service_account_is_refused" {
  command = plan

  variables {
    service_account = "orders-?"
  }

  expect_failures = [var.service_account]
}

run "other_boundary_is_refused" {
  command = plan

  variables {
    permissions_boundary_name = "AdministratorAccess"
  }

  expect_failures = [var.permissions_boundary_name]
}

run "empty_statements_are_refused" {
  command = plan

  variables {
    statements = []
  }

  expect_failures = [var.statements]
}

run "sid_with_other_characters_is_refused" {
  command = plan

  variables {
    statements = [{ sid = "Read-It", actions = ["sns:Publish"], resources = ["*"] }]
  }

  expect_failures = [var.statements]
}

run "repeated_sid_is_refused" {
  command = plan

  variables {
    statements = [
      { sid = "Same", actions = ["sns:Publish"], resources = ["*"] },
      { sid = "Same", actions = ["sqs:SendMessage"], resources = ["*"] },
    ]
  }

  expect_failures = [var.statements]
}

run "every_action_is_refused" {
  command = plan

  variables {
    statements = [{ sid = "All", actions = ["*"], resources = ["*"] }]
  }

  expect_failures = [var.statements]
}

run "every_action_of_a_service_is_refused" {
  command = plan

  variables {
    statements = [
      { sid = "Fine", actions = ["sns:Publish"], resources = ["*"] },
      { sid = "Service", actions = ["s3:GetObject", "s3:*"], resources = ["*"] },
    ]
  }

  expect_failures = [var.statements]
}

run "question_mark_before_the_star_is_refused" {
  command = plan

  variables {
    statements = [{ sid = "Service", actions = ["s3:?*"], resources = ["*"] }]
  }

  expect_failures = [var.statements]
}

run "question_mark_after_the_star_is_refused" {
  command = plan

  variables {
    statements = [{ sid = "Service", actions = ["s3:*?"], resources = ["*"] }]
  }

  expect_failures = [var.statements]
}

run "every_action_written_with_a_question_mark_is_refused" {
  command = plan

  variables {
    statements = [{ sid = "All", actions = ["?*"], resources = ["*"] }]
  }

  expect_failures = [var.statements]
}

run "partial_wildcards_are_accepted" {
  command = plan

  variables {
    statements = [{ sid = "Partial", actions = ["s3:Get*", "kms:GenerateDataKey*"], resources = ["*"] }]
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.this.policy).Statement[0].Action == ["s3:Get*", "kms:GenerateDataKey*"]
    error_message = "partial wildcards are written as given"
  }
}
