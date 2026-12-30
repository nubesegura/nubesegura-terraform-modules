data "aws_partition" "current" {}

data "aws_caller_identity" "current" {}

locals {
  # The boundary is never created here (account baseline). Its ARN is built from the name, so the deploy role needs no
  # iam:ListPolicies/GetPolicy; a missing policy fails when IAM creates the role.
  boundary_policy_arn = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:policy/${var.permissions_boundary_name}"
  stem                = join("-", compact([var.region_code, var.context, var.descriptor]))
  cluster_name        = "eksc-${local.stem}-${var.env_type}"
  role_name           = "iamr-${local.stem}-cluster-${var.env_type}"
  policy_name         = "iamp-${local.stem}-cluster-secrets-${var.env_type}"
  # EKS writes to this exact name; creating it first gives it retention and the key.
  log_group_name = "/aws/eks/${local.cluster_name}/cluster"

  trust_policy = {
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "eks.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  }

  # Envelope encryption of the Kubernetes secrets: the secrets key only.
  secrets_policy = {
    Version = "2012-10-17"
    Statement = [{
      Sid      = "UseTheSecretsKey"
      Effect   = "Allow"
      Action   = ["kms:Encrypt", "kms:Decrypt", "kms:ListGrants", "kms:DescribeKey"]
      Resource = var.secrets_kms_key_arn
    }]
  }
}

resource "aws_iam_role" "this" {
  name                 = local.role_name
  description          = "Cluster role of ${local.cluster_name}"
  max_session_duration = 3600
  permissions_boundary = local.boundary_policy_arn
  assume_role_policy   = jsonencode(local.trust_policy)

  lifecycle {
    precondition {
      condition     = length(local.role_name) <= 64
      error_message = "the role name iamr-<region_code>-<context>[-<descriptor>]-cluster-<env_type> must have at most 64 characters: shorten descriptor."
    }
  }
}

resource "aws_iam_role_policy_attachment" "cluster" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonEKSClusterPolicy"
}

resource "aws_iam_role_policy" "secrets" {
  name   = local.policy_name
  role   = aws_iam_role.this.id
  policy = jsonencode(local.secrets_policy)
}

resource "aws_cloudwatch_log_group" "this" {
  name              = local.log_group_name
  retention_in_days = var.log_retention_days
  kms_key_id        = var.log_group_kms_key_arn
}

# Private endpoint, API authentication, no implicit administrator and the five log types have no input on purpose.
resource "aws_eks_cluster" "this" {
  name                          = local.cluster_name
  role_arn                      = aws_iam_role.this.arn
  version                       = var.kubernetes_version
  enabled_cluster_log_types     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
  bootstrap_self_managed_addons = false
  deletion_protection           = var.deletion_protection

  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = false
  }

  vpc_config {
    subnet_ids              = var.subnet_ids
    endpoint_private_access = true
    endpoint_public_access  = false
  }

  encryption_config {
    provider {
      key_arn = var.secrets_kms_key_arn
    }
    resources = ["secrets"]
  }

  kubernetes_network_config {
    ip_family         = "ipv4"
    service_ipv4_cidr = var.service_ipv4_cidr
  }

  upgrade_policy {
    support_type = "STANDARD"
  }

  tags = { Name = local.cluster_name }

  # The permissions and the log group must exist before the cluster and outlive it.
  depends_on = [
    aws_iam_role.this,
    aws_iam_role_policy_attachment.cluster,
    aws_iam_role_policy.secrets,
    aws_cloudwatch_log_group.this,
  ]
}
