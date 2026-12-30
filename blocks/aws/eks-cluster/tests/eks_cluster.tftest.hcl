# Secure defaults, fixed values, the exact policy of the role, names, and every input the block refuses.
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "000000000000" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws", dns_suffix = "amazonaws.com" }
  }
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::000000000000:role/iamr-useast2-demo-cluster-dev" }
  }
  mock_resource "aws_eks_cluster" {
    defaults = { certificate_authority = [{ data = "Y2E=" }] }
  }
}

variables {
  context                   = "demo"
  region_code               = "useast2"
  env_type                  = "dev"
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
  kubernetes_version        = "1.33"
  subnet_ids                = ["subnet-00000000000000001", "subnet-00000000000000002"]
  secrets_kms_key_arn       = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000001"
  log_group_kms_key_arn     = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000002"
  log_retention_days        = 30
}

run "secure_defaults_and_fixed_values" {
  command = apply

  assert {
    condition     = aws_eks_cluster.this.name == "eksc-useast2-demo-dev" && aws_iam_role.this.name == "iamr-useast2-demo-cluster-dev" && aws_iam_role_policy.secrets.name == "iamp-useast2-demo-cluster-secrets-dev" && aws_cloudwatch_log_group.this.name == "/aws/eks/eksc-useast2-demo-dev/cluster"
    error_message = "names by formula"
  }
  assert {
    condition     = aws_eks_cluster.this.tags == tomap({ Name = "eksc-useast2-demo-dev" })
    error_message = "only the Name tag"
  }
  assert {
    condition     = aws_eks_cluster.this.vpc_config[0].endpoint_private_access && !aws_eks_cluster.this.vpc_config[0].endpoint_public_access
    error_message = "private endpoint only"
  }
  assert {
    condition     = aws_eks_cluster.this.access_config[0].authentication_mode == "API" && !aws_eks_cluster.this.access_config[0].bootstrap_cluster_creator_admin_permissions
    error_message = "API authentication without an implicit administrator"
  }
  assert {
    condition     = !aws_eks_cluster.this.bootstrap_self_managed_addons && aws_eks_cluster.this.deletion_protection && aws_eks_cluster.this.upgrade_policy[0].support_type == "STANDARD" && aws_eks_cluster.this.kubernetes_network_config[0].ip_family == "ipv4"
    error_message = "no self managed add-ons, deletion protection, standard support, ipv4"
  }
  assert {
    condition     = aws_eks_cluster.this.enabled_cluster_log_types == toset(["api", "audit", "authenticator", "controllerManager", "scheduler"])
    error_message = "the five log types"
  }
  assert {
    condition     = aws_eks_cluster.this.encryption_config[0].provider[0].key_arn == var.secrets_kms_key_arn && aws_eks_cluster.this.encryption_config[0].resources == toset(["secrets"])
    error_message = "encrypted secrets"
  }
  assert {
    condition     = aws_cloudwatch_log_group.this.kms_key_id == var.log_group_kms_key_arn && aws_cloudwatch_log_group.this.retention_in_days == 30
    error_message = "encrypted log group with retention"
  }
  assert {
    condition     = aws_iam_role.this.permissions_boundary == "arn:aws:iam::000000000000:policy/iamp-useast2-baseline-boundary-org" && aws_iam_role.this.max_session_duration == 3600
    error_message = "boundary and one hour sessions"
  }
  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement == [{ Effect = "Allow", Principal = { Service = "eks.amazonaws.com" }, Action = "sts:AssumeRole" }]
    error_message = "only EKS assumes the role"
  }
  assert {
    condition     = aws_iam_role_policy_attachment.cluster.policy_arn == "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
    error_message = "the cluster policy"
  }
  assert {
    condition = jsondecode(aws_iam_role_policy.secrets.policy) == {
      Version   = "2012-10-17"
      Statement = [{ Sid = "UseTheSecretsKey", Effect = "Allow", Action = ["kms:Encrypt", "kms:Decrypt", "kms:ListGrants", "kms:DescribeKey"], Resource = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000001" }]
    }
    error_message = "exact secrets policy"
  }
  assert {
    condition     = output.cluster_name == "eksc-useast2-demo-dev" && output.cluster_certificate_authority == "Y2E=" && output.log_group_name == aws_cloudwatch_log_group.this.name
    error_message = "outputs"
  }
}

run "relaxed_protection_descriptor_and_service_range" {
  command = plan

  variables {
    deletion_protection = false
    descriptor          = "apps"
    service_ipv4_cidr   = "172.20.0.0/16"
  }

  assert {
    condition     = !aws_eks_cluster.this.deletion_protection && aws_eks_cluster.this.name == "eksc-useast2-demo-apps-dev" && aws_eks_cluster.this.kubernetes_network_config[0].service_ipv4_cidr == "172.20.0.0/16"
    error_message = "the three inputs"
  }
}

run "role_name_over_64_characters_is_refused" {
  command = plan

  variables {
    descriptor = "abcdefghijklmnopqrstu-abcdefghijklmnopqrst"
  }

  expect_failures = [aws_iam_role.this]
}

run "version_with_patch_is_refused" {
  command = plan

  variables {
    kubernetes_version = "1.33.1"
  }

  expect_failures = [var.kubernetes_version]
}

run "one_subnet_is_refused" {
  command = plan

  variables {
    subnet_ids = ["subnet-00000000000000001"]
  }

  expect_failures = [var.subnet_ids]
}

run "repeated_subnet_is_refused" {
  command = plan

  variables {
    subnet_ids = ["subnet-00000000000000001", "subnet-00000000000000001"]
  }

  expect_failures = [var.subnet_ids]
}

run "key_aliases_are_refused" {
  command = plan

  variables {
    secrets_kms_key_arn   = "arn:aws:kms:us-east-2:000000000000:alias/kms-useast2-demo-secrets-dev"
    log_group_kms_key_arn = "alias/kms-useast2-demo-data-dev"
  }

  expect_failures = [var.secrets_kms_key_arn, var.log_group_kms_key_arn]
}

run "other_retention_is_refused" {
  command = plan

  variables {
    log_retention_days = 0
  }

  expect_failures = [var.log_retention_days]
}

run "public_service_range_is_refused" {
  command = plan

  variables {
    service_ipv4_cidr = "8.8.0.0/16"
  }

  expect_failures = [var.service_ipv4_cidr]
}

run "too_small_service_range_is_refused" {
  command = plan

  variables {
    service_ipv4_cidr = "10.100.0.0/25"
  }

  expect_failures = [var.service_ipv4_cidr]
}

run "other_boundary_is_refused" {
  command = plan

  variables {
    permissions_boundary_name = "AdministratorAccess"
  }

  expect_failures = [var.permissions_boundary_name]
}
