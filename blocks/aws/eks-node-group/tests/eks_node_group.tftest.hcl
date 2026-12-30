# Hardened nodes, tags, taints, version, and every input the block refuses.
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "000000000000" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws", dns_suffix = "amazonaws.com" }
  }
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::000000000000:role/iamr-useast2-demo-node-dev" }
  }
  mock_resource "aws_launch_template" {
    defaults = { id = "lt-00000000000000001", latest_version = 3 }
  }
  mock_resource "aws_eks_node_group" {
    defaults = { resources = [{ autoscaling_groups = [{ name = "eks-demo" }], remote_access_security_group_id = "" }] }
  }
}

variables {
  context                   = "demo"
  region_code               = "useast2"
  env_type                  = "dev"
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
  cluster_name              = "eksc-useast2-demo-dev"
  subnet_ids                = ["subnet-00000000000000001", "subnet-00000000000000002"]
  security_group_ids        = ["sg-00000000000000001"]
  instance_types            = ["t4g.medium"]
  scaling                   = { min = 1, desired = 2, max = 3 }
  volume_kms_key_arn        = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000001"
  propagated_tags           = { team-owner = "demo-team", env-type = "dev" }
}

run "hardened_nodes_and_defaults" {
  command = apply

  assert {
    condition     = aws_eks_node_group.this.node_group_name == "eksng-useast2-demo-dev" && aws_iam_role.this.name == "iamr-useast2-demo-node-dev" && aws_launch_template.this.name == "lt-useast2-demo-node-dev"
    error_message = "names by formula"
  }
  assert {
    condition     = aws_launch_template.this.metadata_options[0].http_tokens == "required" && aws_launch_template.this.metadata_options[0].http_put_response_hop_limit == 1
    error_message = "metadata tokens and hop limit 1"
  }
  assert {
    condition     = aws_launch_template.this.block_device_mappings[0].device_name == "/dev/xvda" && aws_launch_template.this.block_device_mappings[0].ebs[0].encrypted == "true" && aws_launch_template.this.block_device_mappings[0].ebs[0].kms_key_id == var.volume_kms_key_arn && aws_launch_template.this.block_device_mappings[0].ebs[0].volume_type == "gp3" && aws_launch_template.this.block_device_mappings[0].ebs[0].volume_size == 20 && aws_launch_template.this.block_device_mappings[0].ebs[0].delete_on_termination == "true"
    error_message = "encrypted gp3 root disk"
  }
  assert {
    condition     = [for t in aws_launch_template.this.tag_specifications : t.resource_type] == ["instance", "volume", "network-interface"]
    error_message = "three tag types"
  }
  assert {
    condition     = aws_launch_template.this.tag_specifications[0].tags == tomap({ team-owner = "demo-team", env-type = "dev", Name = "ec2-useast2-demo-node-dev" }) && aws_launch_template.this.tag_specifications[1].tags == tomap({ team-owner = "demo-team", env-type = "dev", Name = "ebs-useast2-demo-node-dev" }) && aws_launch_template.this.tag_specifications[2].tags == tomap({ team-owner = "demo-team", env-type = "dev" })
    error_message = "received tags on instances, volumes and interfaces"
  }
  assert {
    condition     = aws_launch_template.this.vpc_security_group_ids == toset(["sg-00000000000000001"]) && aws_launch_template.this.image_id == null && aws_launch_template.this.user_data == null
    error_message = "the given groups, no image and no user data"
  }
  assert {
    condition     = aws_eks_node_group.this.ami_type == "AL2023_ARM_64_STANDARD" && aws_eks_node_group.this.capacity_type == "ON_DEMAND" && aws_eks_node_group.this.update_config[0].max_unavailable == 1 && length(aws_eks_node_group.this.taint) == 0 && local.role_name == aws_iam_role.this.name
    error_message = "defaults"
  }
  assert {
    condition     = aws_eks_node_group.this.launch_template[0].id == "lt-00000000000000001" && aws_eks_node_group.this.launch_template[0].version == "3"
    error_message = "template by id and latest version"
  }
  assert {
    condition     = aws_iam_role.this.permissions_boundary == "arn:aws:iam::000000000000:policy/iamp-useast2-baseline-boundary-org"
    error_message = "boundary"
  }
  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement == [{ Effect = "Allow", Principal = { Service = "ec2.amazonaws.com" }, Action = "sts:AssumeRole" }]
    error_message = "only EC2 assumes the role"
  }
  assert {
    condition     = [aws_iam_role_policy_attachment.worker.policy_arn, aws_iam_role_policy_attachment.cni.policy_arn, aws_iam_role_policy_attachment.registry.policy_arn] == ["arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy", "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy", "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPullOnly"]
    error_message = "the three node policies"
  }
  assert {
    condition     = output.autoscaling_group_name == "eks-demo" && output.launch_template_id == "lt-00000000000000001" && var.kubernetes_version == null
    error_message = "outputs, and no version by default"
  }
}

run "version_taints_and_instance_tags" {
  command = plan

  variables {
    kubernetes_version = "1.33"
    instance_tags      = { schedule = "office" }
    taints             = [{ key = "dedicated", value = "system", effect = "NO_SCHEDULE" }, { key = "batch", effect = "PREFER_NO_SCHEDULE" }]
  }

  assert {
    condition     = aws_eks_node_group.this.version == "1.33"
    error_message = "set version"
  }
  assert {
    condition     = length(aws_eks_node_group.this.taint) == 2
    error_message = "both taints"
  }
  assert {
    condition     = aws_launch_template.this.tag_specifications[0].tags["schedule"] == "office" && !contains(keys(aws_launch_template.this.tag_specifications[1].tags), "schedule") && !contains(keys(aws_launch_template.this.tag_specifications[2].tags), "schedule")
    error_message = "instance_tags only on instances"
  }
}

run "role_name_over_64_characters_is_refused" {
  command = plan

  variables {
    descriptor = "abcdefghijklmnopqrstuvw-abcdefghijklmnopqrstuvw"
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

run "one_subnet_and_no_group_are_refused" {
  command = plan

  variables {
    subnet_ids         = ["subnet-00000000000000001"]
    security_group_ids = []
    instance_types     = []
  }

  expect_failures = [var.subnet_ids, var.security_group_ids, var.instance_types]
}

run "other_image_and_capacity_are_refused" {
  command = plan

  variables {
    ami_type      = "BOTTLEROCKET_ARM_64"
    capacity_type = "CAPACITY_BLOCK"
  }

  expect_failures = [var.ami_type, var.capacity_type]
}

run "zero_minimum_is_refused" {
  command = plan

  variables {
    scaling = { min = 0, desired = 1, max = 1 }
  }

  expect_failures = [var.scaling]
}

run "desired_over_maximum_is_refused" {
  command = plan

  variables {
    scaling = { min = 1, desired = 4, max = 3 }
  }

  expect_failures = [var.scaling]
}

run "key_alias_is_refused" {
  command = plan

  variables {
    volume_kms_key_arn = "alias/kms-useast2-demo-data-dev"
  }

  expect_failures = [var.volume_kms_key_arn]
}

run "small_disk_is_refused" {
  command = plan

  variables {
    volume_size_gb = 19
  }

  expect_failures = [var.volume_size_gb]
}

run "large_disk_is_refused" {
  command = plan

  variables {
    volume_size_gb = 101
  }

  expect_failures = [var.volume_size_gb]
}

run "other_taint_effect_is_refused" {
  command = plan

  variables {
    taints = [{ key = "dedicated", effect = "NoSchedule" }]
  }

  expect_failures = [var.taints]
}

run "empty_propagated_tags_are_refused" {
  command = plan

  variables {
    propagated_tags = {}
  }

  expect_failures = [var.propagated_tags]
}

run "name_in_instance_tags_is_refused" {
  command = plan

  variables {
    instance_tags = { Name = "other" }
  }

  expect_failures = [var.instance_tags]
}

run "other_boundary_is_refused" {
  command = plan

  variables {
    permissions_boundary_name = "AdministratorAccess"
  }

  expect_failures = [var.permissions_boundary_name]
}

run "instance_tags_over_propagated_tags_are_refused" {
  command = plan

  variables {
    instance_tags = { env-type = "other" }
  }

  expect_failures = [var.instance_tags]
}
