data "aws_partition" "current" {}

data "aws_caller_identity" "current" {}

locals {
  # The boundary is never created here (account baseline). Its ARN is built from the name, so the deploy role needs no
  # iam:ListPolicies/GetPolicy; a missing policy fails when IAM creates the role.
  boundary_policy_arn = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:policy/${var.permissions_boundary_name}"
  role_segments       = "${var.region_code}-${var.context}-${var.descriptor}-${var.env_type}"
  role_name           = "iamr-${local.role_segments}"
  policy_name         = "iamp-${local.role_segments}"

  # Only EKS Pod Identity may assume the role, and only for this account, cluster, namespace and service account. The
  # three request tags are the session tags that EKS adds, so the association must keep them.
  trust_policy = {
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "pods.eks.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:TagSession"]
      Condition = {
        StringEquals = {
          "aws:SourceAccount"                         = data.aws_caller_identity.current.account_id
          "aws:RequestTag/kubernetes-namespace"       = var.namespace
          "aws:RequestTag/kubernetes-service-account" = var.service_account
          "aws:RequestTag/eks-cluster-name"           = var.cluster_name
        }
      }
    }]
  }

  # IAM keeps one value as a string and several as a list; written that way, as lambda-function does.
  policy_statements = [for s in var.statements : merge(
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

# The role carries the boundary and one inline policy; no managed policy is attached.
resource "aws_iam_role" "this" {
  name                 = local.role_name
  description          = coalesce(var.description, "Pod identity role of the ${var.descriptor} workload (${var.env_type})")
  max_session_duration = 3600
  permissions_boundary = local.boundary_policy_arn
  assume_role_policy   = jsonencode(local.trust_policy)

  lifecycle {
    precondition {
      condition     = length(local.role_name) <= 64
      error_message = "the role name iamr-<region_code>-<context>-<descriptor>-<env_type> must have at most 64 characters: shorten descriptor."
    }
  }
}

resource "aws_iam_role_policy" "this" {
  name = local.policy_name
  role = aws_iam_role.this.id

  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = local.policy_statements
  })
}

# disable_session_tags and target_role_arn are not offered: without the session tags the trust conditions never match.
resource "aws_eks_pod_identity_association" "this" {
  cluster_name    = var.cluster_name
  namespace       = var.namespace
  service_account = var.service_account
  role_arn        = aws_iam_role.this.arn

  # Pods must not get the role before it holds its permissions.
  depends_on = [aws_iam_role_policy.this]
}
