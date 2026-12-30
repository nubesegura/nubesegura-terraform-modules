# Extra subnet tags keep Name, per subnet type, and the reserved keys are refused.
mock_provider "aws" {
  mock_data "aws_region" {
    defaults = { region = "us-east-2" }
  }
  mock_data "aws_availability_zones" {
    defaults = { names = ["us-east-2a", "us-east-2b"] }
  }
}

variables {
  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  cidr_block  = "10.0.0.0/16"
}

run "extra_tags_keep_name" {
  command = plan

  variables {
    public_subnet_tags  = { "kubernetes.io/role/elb" = "1" }
    private_subnet_tags = { "kubernetes.io/role/internal-elb" = "1" }
  }

  assert {
    condition     = aws_subnet.public["a"].tags == tomap({ "kubernetes.io/role/elb" = "1", Name = "snet-useast2-demo-public-a-dev" })
    error_message = "public tags with Name"
  }
  assert {
    condition     = aws_subnet.private["b"].tags == tomap({ "kubernetes.io/role/internal-elb" = "1", Name = "snet-useast2-demo-private-b-dev" })
    error_message = "private tags with Name"
  }
}

run "name_key_is_refused" {
  command = plan

  variables {
    public_subnet_tags  = { Name = "other" }
    private_subnet_tags = { Name = "other" }
  }

  expect_failures = [var.public_subnet_tags, var.private_subnet_tags]
}

run "aws_prefix_is_refused" {
  command = plan

  variables {
    public_subnet_tags  = { "aws:cloudformation:stack-name" = "x" }
    private_subnet_tags = { "AWS:x" = "x" }
  }

  expect_failures = [var.public_subnet_tags, var.private_subnet_tags]
}
