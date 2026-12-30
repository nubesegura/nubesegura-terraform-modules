data "aws_partition" "current" {}

data "aws_caller_identity" "current" {}

locals {
  # The boundary is never created here (account baseline). Its ARN is built from the name, so the deploy role needs no
  # iam:ListPolicies/GetPolicy; a missing policy fails when IAM creates the role.
  boundary_policy_arn = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:policy/${var.permissions_boundary_name}"
  stem                = join("-", compact([var.region_code, var.context, var.descriptor]))
  node_group_name     = "eksng-${local.stem}-${var.env_type}"
  role_name           = "iamr-${local.stem}-node-${var.env_type}"
  template_name       = "lt-${local.stem}-node-${var.env_type}"
  server_name         = "ec2-${local.stem}-node-${var.env_type}"
  volume_name         = "ebs-${local.stem}-node-${var.env_type}"

  trust_policy = {
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  }
}

resource "aws_iam_role" "this" {
  name                 = local.role_name
  description          = "Node role of ${local.node_group_name}"
  max_session_duration = 3600
  permissions_boundary = local.boundary_policy_arn
  assume_role_policy   = jsonencode(local.trust_policy)

  lifecycle {
    precondition {
      condition     = length(local.role_name) <= 64
      error_message = "the role name iamr-<region_code>-<context>[-<descriptor>]-node-<env_type> must have at most 64 characters: shorten descriptor."
    }
  }
}

resource "aws_iam_role_policy_attachment" "worker" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "cni" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonEKS_CNI_Policy"
}

resource "aws_iam_role_policy_attachment" "registry" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonEC2ContainerRegistryPullOnly"
}

# No image, key pair or user data: EKS provides the image of ami_type and joins the nodes.
resource "aws_launch_template" "this" {
  name                   = local.template_name
  vpc_security_group_ids = var.security_group_ids

  # Hop limit 1 keeps pods away from the instance metadata, and so from the node role.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = var.volume_size_gb
      volume_type           = "gp3"
      encrypted             = "true"
      kms_key_id            = var.volume_kms_key_arn
      delete_on_termination = "true"
    }
  }

  # default_tags of the provider do not reach what a launch template creates.
  tag_specifications {
    resource_type = "instance"
    tags          = merge(var.propagated_tags, var.instance_tags, { Name = local.server_name })
  }

  tag_specifications {
    resource_type = "volume"
    tags          = merge(var.propagated_tags, { Name = local.volume_name })
  }

  tag_specifications {
    resource_type = "network-interface"
    tags          = var.propagated_tags
  }
}

resource "aws_eks_node_group" "this" {
  cluster_name    = var.cluster_name
  node_group_name = local.node_group_name
  node_role_arn   = aws_iam_role.this.arn
  subnet_ids      = var.subnet_ids
  version         = var.kubernetes_version
  instance_types  = var.instance_types
  ami_type        = var.ami_type
  capacity_type   = var.capacity_type

  scaling_config {
    min_size     = var.scaling.min
    desired_size = var.scaling.desired
    max_size     = var.scaling.max
  }

  update_config {
    max_unavailable = 1
  }

  launch_template {
    id      = aws_launch_template.this.id
    version = aws_launch_template.this.latest_version
  }

  dynamic "taint" {
    for_each = var.taints

    content {
      key    = taint.value.key
      value  = taint.value.value
      effect = taint.value.effect
    }
  }

  # The permissions must exist before the nodes join and outlive them.
  depends_on = [
    aws_iam_role_policy_attachment.worker,
    aws_iam_role_policy_attachment.cni,
    aws_iam_role_policy_attachment.registry,
  ]
}
