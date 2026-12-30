# Inputs the block refuses.
mock_provider "aws" {}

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

run "ssm_image_is_rejected" {
  command = plan

  variables {
    image_id = "resolve:ssm:/demo/image"
  }

  expect_failures = [var.image_id]
}

run "max_equal_to_min_is_rejected" {
  command = plan

  variables {
    max_size = 1
  }

  expect_failures = [var.max_size]
}

run "grace_not_below_warmup_is_rejected" {
  command = plan

  variables {
    health_check_grace_period = 120
  }

  expect_failures = [var.health_check_grace_period]
}

run "missing_resource_label_is_rejected" {
  command = plan

  variables {
    target_tracking = { requests = { target_value = 10, predefined_metric_type = "ALBRequestCountPerTarget" } }
  }

  expect_failures = [var.target_tracking]
}

run "resource_label_on_cpu_is_rejected" {
  command = plan

  variables {
    target_tracking = { cpu = { target_value = 60, predefined_metric_type = "ASGAverageCPUUtilization", resource_label = "demo" } }
  }

  expect_failures = [var.target_tracking]
}

run "name_tag_is_rejected" {
  command = plan

  variables {
    propagated_tags = { Name = "demo" }
  }

  expect_failures = [var.propagated_tags]
}

run "gp2_root_volume_is_rejected" {
  command = plan

  variables {
    root_volume = { type = "gp2" }
  }

  expect_failures = [var.root_volume]
}
