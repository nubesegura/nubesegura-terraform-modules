# Inputs the block refuses.
mock_provider "aws" {}

variables {
  context           = "demo"
  region_code       = "useast2"
  env_type          = "dev"
  alarm_action_arns = ["arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alarms-dev"]
}

run "both_metric_and_queries_is_rejected" {
  command = plan

  variables {
    alarms = {
      a = {
        descriptor          = "one"
        description         = "Rejected input."
        comparison_operator = "GreaterThanThreshold"
        threshold           = 0
        evaluation_periods  = 1
        treat_missing_data  = "notBreaching"
        metric              = { namespace = "Demo", metric_name = "Count", statistic = "Sum", period = 60 }
        metric_queries      = [{ id = "a", expression = "1", return_data = true }]
      }
    }
  }

  expect_failures = [var.alarms]
}

run "neither_metric_nor_queries_is_rejected" {
  command = plan

  variables {
    alarms = {
      a = {
        descriptor          = "one"
        description         = "Rejected input."
        comparison_operator = "GreaterThanThreshold"
        threshold           = 0
        evaluation_periods  = 1
        treat_missing_data  = "notBreaching"
      }
    }
  }

  expect_failures = [var.alarms]
}

run "two_returned_queries_are_rejected" {
  command = plan

  variables {
    alarms = {
      a = {
        descriptor          = "one"
        description         = "Rejected input."
        comparison_operator = "GreaterThanThreshold"
        threshold           = 0
        evaluation_periods  = 1
        treat_missing_data  = "notBreaching"
        metric_queries      = [{ id = "a", expression = "1", return_data = true }, { id = "b", expression = "2", return_data = true }]
      }
    }
  }

  expect_failures = [var.alarms]
}

run "duplicated_descriptor_is_rejected" {
  command = plan

  variables {
    alarms = {
      a = {
        descriptor          = "one"
        description         = "Rejected input."
        comparison_operator = "GreaterThanThreshold"
        threshold           = 0
        evaluation_periods  = 1
        treat_missing_data  = "notBreaching"
        metric              = { namespace = "Demo", metric_name = "Count", statistic = "Sum", period = 60 }
      }
      b = {
        descriptor          = "one"
        description         = "Rejected input."
        comparison_operator = "GreaterThanThreshold"
        threshold           = 0
        evaluation_periods  = 1
        treat_missing_data  = "notBreaching"
        metric              = { namespace = "Demo", metric_name = "Count", statistic = "Sum", period = 60 }
      }
    }
  }

  expect_failures = [var.alarms]
}

run "datapoints_above_periods_is_rejected" {
  command = plan

  variables {
    alarms = {
      a = {
        descriptor          = "one"
        description         = "Rejected input."
        comparison_operator = "GreaterThanThreshold"
        threshold           = 0
        evaluation_periods  = 1
        treat_missing_data  = "notBreaching"
        metric              = { namespace = "Demo", metric_name = "Count", statistic = "Sum", period = 60 }
        datapoints_to_alarm = 2
      }
    }
  }

  expect_failures = [var.alarms]
}

run "unknown_missing_data_value_is_rejected" {
  command = plan

  variables {
    alarms = {
      a = {
        descriptor          = "one"
        description         = "Rejected input."
        comparison_operator = "GreaterThanThreshold"
        threshold           = 0
        evaluation_periods  = 1
        treat_missing_data  = "never"
        metric              = { namespace = "Demo", metric_name = "Count", statistic = "Sum", period = 60 }
      }
    }
  }

  expect_failures = [var.alarms]
}
