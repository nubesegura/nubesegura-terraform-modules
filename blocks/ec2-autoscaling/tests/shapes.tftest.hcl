# What the block creates.
mock_provider "aws" {
  # The provider checks the template id that the group receives, so a random mock string is refused.
  mock_resource "aws_launch_template" {
    defaults = {
      id             = "lt-00000000000000000"
      latest_version = 1
    }
  }
}

variables {
  context              = "demo"
  region_code          = "useast2"
  env_type             = "dev"
  descriptor           = "api"
  image_id             = "ami-00000000000000000"
  instance_type        = "t4g.micro"
  instance_profile_arn = "arn:aws:iam::000000000000:instance-profile/demo"
  security_group_ids   = ["sg-00000000000000000"]
  subnet_ids           = ["subnet-00000000000000000", "subnet-11111111111111111"]
  min_size             = 1
  max_size             = 2
  propagated_tags      = { env-type = "dev" }
}

run "secure_defaults_with_required_inputs_only" {
  command = apply

  assert {
    condition     = aws_launch_template.this.metadata_options[0].http_tokens == "required" && aws_launch_template.this.metadata_options[0].http_put_response_hop_limit == 1 && aws_launch_template.this.key_name == null && aws_launch_template.this.network_interfaces[0].associate_public_ip_address == "false" && !aws_launch_template.this.disable_api_termination
    error_message = "IMDSv2, no key pair, no public address, no termination protection"
  }
  assert {
    condition     = aws_launch_template.this.block_device_mappings[0].device_name == "/dev/xvda" && aws_launch_template.this.block_device_mappings[0].ebs[0].encrypted == "true" && aws_launch_template.this.block_device_mappings[0].ebs[0].delete_on_termination == "true" && aws_launch_template.this.block_device_mappings[0].ebs[0].volume_size == 8 && aws_launch_template.this.block_device_mappings[0].ebs[0].volume_type == "gp3" && aws_launch_template.this.credit_specification[0].cpu_credits == "standard"
    error_message = "encrypted 8 GB gp3 root volume, standard credits"
  }
  assert {
    condition     = aws_autoscaling_group.this.health_check_type == "EC2" && aws_autoscaling_group.this.health_check_grace_period == 60 && aws_autoscaling_group.this.default_instance_warmup == 120 && aws_autoscaling_group.this.min_elb_capacity == 0 && !aws_autoscaling_group.this.force_delete && aws_autoscaling_group.this.wait_for_capacity_timeout == "15m" && length(aws_autoscaling_group.this.enabled_metrics) == 13 && aws_autoscaling_group.this.metrics_granularity == "1Minute" && length(aws_autoscaling_group.this.instance_refresh) == 0
    error_message = "EC2 health check, group metrics, no instance refresh"
  }
  assert {
    condition     = aws_autoscaling_group.this.launch_template[0].version == tostring(aws_launch_template.this.latest_version) && can(tonumber(aws_autoscaling_group.this.launch_template[0].version))
    error_message = "the group uses a version number"
  }
  assert {
    condition     = aws_autoscaling_lifecycle_hook.launch.name == "asgh-useast2-demo-api-launch-dev" && one(aws_autoscaling_group.this.initial_lifecycle_hook).name == aws_autoscaling_lifecycle_hook.launch.name && one(aws_autoscaling_group.this.initial_lifecycle_hook).heartbeat_timeout == 600 && aws_autoscaling_lifecycle_hook.launch.heartbeat_timeout == 600 && one(aws_autoscaling_group.this.initial_lifecycle_hook).default_result == "CONTINUE" && aws_autoscaling_lifecycle_hook.launch.default_result == "CONTINUE" && one(aws_autoscaling_group.this.initial_lifecycle_hook).lifecycle_transition == aws_autoscaling_lifecycle_hook.launch.lifecycle_transition
    error_message = "the same launch hook in its two places"
  }
  assert {
    condition     = length(aws_autoscaling_lifecycle_hook.termination) == 0 && length(aws_autoscaling_policy.target_tracking) == 0 && output.termination_hook_name == null
    error_message = "no termination hook and no policies"
  }
  assert {
    condition     = aws_launch_template.this.name == "lt-useast2-demo-api-dev" && output.group_name == "asg-useast2-demo-api-dev" && aws_autoscaling_group.this.name == output.group_name
    error_message = "names"
  }
  assert {
    condition = (
      length(aws_launch_template.this.tag_specifications) == 3 &&
      aws_launch_template.this.tag_specifications[0].tags["Name"] == "ec2-useast2-demo-api-dev" &&
      aws_launch_template.this.tag_specifications[1].tags["Name"] == "ebs-useast2-demo-api-dev" &&
      !contains(keys(aws_launch_template.this.tag_specifications[2].tags), "Name") &&
      alltrue([for s in aws_launch_template.this.tag_specifications : s.tags["env-type"] == "dev"])
    )
    error_message = "tags of servers, volumes and interfaces"
  }
  assert {
    condition     = length(aws_autoscaling_group.this.tag) == 2 && alltrue([for t in aws_autoscaling_group.this.tag : t.propagate_at_launch && (t.key == "Name" ? t.value == "ec2-useast2-demo-api-dev" : t.value == "dev")])
    error_message = "tags of the group"
  }
}

run "dev_values_behind_a_load_balancer" {
  command = apply

  variables {
    context           = "oecalc"
    descriptor        = "instance"
    target_group_arns = ["arn:aws:elasticloadbalancing:us-east-2:000000000000:targetgroup/demo/2222222222222222"]
    termination_hook  = { heartbeat_seconds = 90 }
    target_tracking = {
      requests = { target_value = 1000, predefined_metric_type = "ALBRequestCountPerTarget", resource_label = "app/demo/0000000000000000/targetgroup/demo/2222222222222222" }
      cpu      = { target_value = 60, predefined_metric_type = "ASGAverageCPUUtilization" }
    }
  }

  assert {
    condition     = aws_autoscaling_group.this.health_check_type == "ELB" && aws_autoscaling_group.this.min_elb_capacity == 1
    error_message = "ELB health check and wait on creation"
  }
  assert {
    condition     = aws_autoscaling_lifecycle_hook.termination[0].name == "asgh-useast2-oecalc-instance-drain-dev" && aws_autoscaling_lifecycle_hook.termination[0].heartbeat_timeout == 90 && aws_autoscaling_lifecycle_hook.termination[0].default_result == "CONTINUE" && aws_autoscaling_lifecycle_hook.termination[0].lifecycle_transition == "autoscaling:EC2_INSTANCE_TERMINATING"
    error_message = "drain hook"
  }
  assert {
    condition     = aws_autoscaling_policy.target_tracking["requests"].name == "asp-useast2-oecalc-instance-requests-dev" && aws_autoscaling_policy.target_tracking["cpu"].target_tracking_configuration[0].target_value == 60
    error_message = "two policies"
  }
}

run "type_without_cpu_credits" {
  command = apply

  variables {
    instance_type = "m7g.medium"
    cpu_credits   = null
  }

  assert {
    condition     = length(aws_launch_template.this.credit_specification) == 0
    error_message = "no credit block"
  }
}
