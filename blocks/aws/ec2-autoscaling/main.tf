locals {
  suffix = "${var.region_code}-${var.context}-${var.descriptor}"

  group_name            = "asg-${local.suffix}-${var.env_type}"
  template_name         = "lt-${local.suffix}-${var.env_type}"
  server_name           = "ec2-${local.suffix}-${var.env_type}"
  volume_name           = "ebs-${local.suffix}-${var.env_type}"
  launch_hook_name      = "asgh-${local.suffix}-launch-${var.env_type}"
  termination_hook_name = var.termination_hook == null ? null : "asgh-${local.suffix}-${var.termination_hook.descriptor}-${var.env_type}"

  has_targets = length(var.target_group_arns) > 0
}

resource "aws_launch_template" "this" {
  name                    = local.template_name
  image_id                = var.image_id
  instance_type           = var.instance_type
  user_data               = var.user_data_base64
  disable_api_termination = var.instance_termination_protection

  iam_instance_profile {
    arn = var.instance_profile_arn
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  dynamic "credit_specification" {
    for_each = var.cpu_credits == null ? [] : [var.cpu_credits]

    content {
      cpu_credits = credit_specification.value
    }
  }

  network_interfaces {
    device_index                = 0
    associate_public_ip_address = "false"
    delete_on_termination       = "true"
    security_groups             = var.security_group_ids
  }

  block_device_mappings {
    device_name = var.root_volume.device_name

    ebs {
      volume_size           = var.root_volume.size_gb
      volume_type           = var.root_volume.type
      kms_key_id            = var.root_volume.kms_key_arn
      encrypted             = "true"
      delete_on_termination = "true"
    }
  }

  # default_tags of the provider do not reach what a launch template creates.
  tag_specifications {
    resource_type = "instance"
    tags          = merge(var.propagated_tags, { Name = local.server_name })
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

# No instance_refresh: the provider moves the group to the new version before it starts a refresh, so a rollback would
# return to the bad version (hashicorp/terraform-provider-aws issue 34189). The caller starts the refresh.
resource "aws_autoscaling_group" "this" {
  name                = local.group_name
  min_size            = var.min_size
  max_size            = var.max_size
  vpc_zone_identifier = var.subnet_ids
  target_group_arns   = var.target_group_arns

  health_check_type         = local.has_targets ? "ELB" : "EC2"
  health_check_grace_period = var.health_check_grace_period
  default_instance_warmup   = var.default_instance_warmup

  metrics_granularity = "1Minute"
  enabled_metrics = [
    "GroupDesiredCapacity",
    "GroupInServiceCapacity",
    "GroupInServiceInstances",
    "GroupMaxSize",
    "GroupMinSize",
    "GroupPendingCapacity",
    "GroupPendingInstances",
    "GroupStandbyCapacity",
    "GroupStandbyInstances",
    "GroupTerminatingCapacity",
    "GroupTerminatingInstances",
    "GroupTotalCapacity",
    "GroupTotalInstances",
  ]

  wait_for_capacity_timeout = var.capacity_timeout
  min_elb_capacity          = local.has_targets ? var.min_size : 0
  force_delete              = false

  launch_template {
    id      = aws_launch_template.this.id
    version = aws_launch_template.this.latest_version
  }

  # Acts on the first server. A later change of this block would replace the group, so it is ignored and
  # aws_autoscaling_lifecycle_hook.launch owns the changes.
  initial_lifecycle_hook {
    name                 = local.launch_hook_name
    lifecycle_transition = "autoscaling:EC2_INSTANCE_LAUNCHING"
    heartbeat_timeout    = var.launch_hook.heartbeat_seconds
    default_result       = var.launch_hook.default_result
  }

  dynamic "tag" {
    for_each = merge(var.propagated_tags, { Name = local.server_name })

    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  lifecycle {
    ignore_changes = [launch_template[0].version, initial_lifecycle_hook]
  }
}

resource "aws_autoscaling_lifecycle_hook" "launch" {
  name                   = local.launch_hook_name
  autoscaling_group_name = aws_autoscaling_group.this.name
  lifecycle_transition   = "autoscaling:EC2_INSTANCE_LAUNCHING"
  heartbeat_timeout      = var.launch_hook.heartbeat_seconds
  default_result         = var.launch_hook.default_result
}

resource "aws_autoscaling_lifecycle_hook" "termination" {
  count = var.termination_hook == null ? 0 : 1

  name                   = local.termination_hook_name
  autoscaling_group_name = aws_autoscaling_group.this.name
  lifecycle_transition   = "autoscaling:EC2_INSTANCE_TERMINATING"
  heartbeat_timeout      = var.termination_hook.heartbeat_seconds
  default_result         = var.termination_hook.default_result
}

resource "aws_autoscaling_policy" "target_tracking" {
  for_each = var.target_tracking

  name                   = "asp-${local.suffix}-${each.key}-${var.env_type}"
  autoscaling_group_name = aws_autoscaling_group.this.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    target_value = each.value.target_value

    predefined_metric_specification {
      predefined_metric_type = each.value.predefined_metric_type
      resource_label         = each.value.resource_label
    }
  }
}
