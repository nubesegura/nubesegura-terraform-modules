# One alarm of each shape that consumers need, and the two settings of ok_action_arns.
mock_provider "aws" {}

variables {
  context           = "demo"
  region_code       = "useast2"
  env_type          = "dev"
  alarm_action_arns = ["arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alarms-dev"]

  alarms = {
    unhealthy_hosts = {
      descriptor          = "unhealthy-hosts"
      description         = "Shape unhealthy hosts."
      comparison_operator = "GreaterThanOrEqualToThreshold"
      threshold           = 1
      evaluation_periods  = 3
      datapoints_to_alarm = 3
      treat_missing_data  = "notBreaching"
      metric = {
        namespace   = "AWS/ApplicationELB"
        metric_name = "UnHealthyHostCount"
        statistic   = "Maximum"
        period      = 60
        dimensions  = { LoadBalancer = "app/demo/0000000000000000", TargetGroup = "targetgroup/demo/0000000000000000" }
      }
    }
    healthy_below_min = {
      descriptor          = "healthy-below-min"
      description         = "Shape healthy below min."
      comparison_operator = "LessThanThreshold"
      threshold           = 2
      evaluation_periods  = 3
      datapoints_to_alarm = 3
      treat_missing_data  = "breaching"
      metric = {
        namespace   = "AWS/ApplicationELB"
        metric_name = "HealthyHostCount"
        statistic   = "Minimum"
        period      = 60
        dimensions  = { LoadBalancer = "app/demo/0000000000000000", TargetGroup = "targetgroup/demo/0000000000000000" }
      }
    }
    elb_5xx = {
      descriptor          = "elb-5xx"
      description         = "Shape elb 5xx."
      comparison_operator = "GreaterThanOrEqualToThreshold"
      threshold           = 5
      evaluation_periods  = 1
      treat_missing_data  = "notBreaching"
      metric = {
        namespace   = "AWS/ApplicationELB"
        metric_name = "HTTPCode_ELB_5XX_Count"
        statistic   = "Sum"
        period      = 300
        dimensions  = { LoadBalancer = "app/demo/0000000000000000" }
      }
    }
    worker_heartbeat = {
      descriptor          = "worker-heartbeat"
      description         = "Shape worker heartbeat."
      comparison_operator = "LessThanThreshold"
      threshold           = 1
      evaluation_periods  = 2
      datapoints_to_alarm = 2
      treat_missing_data  = "breaching"
      metric = {
        namespace   = "DemoApp"
        metric_name = "WorkerAlive"
        statistic   = "Sum"
        period      = 300
      }
    }
    port_allocation = {
      descriptor          = "port-allocation"
      description         = "Shape port allocation."
      comparison_operator = "GreaterThanThreshold"
      threshold           = 0
      evaluation_periods  = 1
      treat_missing_data  = "notBreaching"
      metric = {
        namespace   = "AWS/NATGateway"
        metric_name = "ErrorPortAllocation"
        statistic   = "Sum"
        period      = 300
        dimensions  = { NatGatewayId = "nat-00000000000000000" }
      }
    }
    packets_drop = {
      descriptor          = "packets-drop"
      description         = "Shape packets drop."
      comparison_operator = "GreaterThanThreshold"
      threshold           = 0
      evaluation_periods  = 3
      datapoints_to_alarm = 2
      treat_missing_data  = "notBreaching"
      metric = {
        namespace   = "AWS/NATGateway"
        metric_name = "PacketsDropCount"
        statistic   = "Sum"
        period      = 300
        dimensions  = { NatGatewayId = "nat-00000000000000000" }
      }
    }
    credits_low = {
      descriptor          = "credits-low"
      description         = "Shape credits low."
      comparison_operator = "LessThanThreshold"
      threshold           = 5
      evaluation_periods  = 12
      datapoints_to_alarm = 12
      treat_missing_data  = "notBreaching"
      metric = {
        namespace   = "AWS/EC2"
        metric_name = "CPUCreditBalance"
        statistic   = "Minimum"
        period      = 300
        dimensions  = { AutoScalingGroupName = "asg-demo" }
      }
    }
    service_cpu = {
      descriptor          = "service-cpu"
      description         = "Shape service cpu."
      comparison_operator = "GreaterThanThreshold"
      threshold           = 80
      evaluation_periods  = 3
      datapoints_to_alarm = 3
      treat_missing_data  = "notBreaching"
      metric = {
        namespace   = "AWS/ECS"
        metric_name = "CPUUtilization"
        statistic   = "Average"
        period      = 300
        dimensions  = { ClusterName = "ecsc-demo", ServiceName = "ecss-demo" }
      }
    }
    db_connections = {
      descriptor          = "db-connections"
      description         = "Shape db connections."
      comparison_operator = "GreaterThanThreshold"
      threshold           = 70
      evaluation_periods  = 2
      treat_missing_data  = "breaching"
      metric = {
        namespace   = "AWS/RDS"
        metric_name = "DatabaseConnections"
        statistic   = "Maximum"
        period      = 300
        dimensions  = { DBInstanceIdentifier = "rds-demo" }
      }
    }
    db_free_storage = {
      descriptor          = "db-free-storage"
      description         = "Shape db free storage."
      comparison_operator = "LessThanThreshold"
      threshold           = 2147483648
      evaluation_periods  = 1
      treat_missing_data  = "breaching"
      metric = {
        namespace   = "AWS/RDS"
        metric_name = "FreeStorageSpace"
        statistic   = "Minimum"
        period      = 300
        dimensions  = { DBInstanceIdentifier = "rds-demo" }
      }
    }
    table_throttle = {
      descriptor          = "table-throttle"
      description         = "Shape metric math."
      comparison_operator = "GreaterThanOrEqualToThreshold"
      threshold           = 1
      evaluation_periods  = 1
      treat_missing_data  = "notBreaching"
      metric_queries = [
        {
          id     = "reads"
          metric = { namespace = "AWS/DynamoDB", metric_name = "ReadThrottleEvents", statistic = "Sum", period = 300, dimensions = { TableName = "tb-demo" } }
        },
        {
          id     = "writes"
          metric = { namespace = "AWS/DynamoDB", metric_name = "WriteThrottleEvents", statistic = "Sum", period = 300, dimensions = { TableName = "tb-demo" } }
        },
        {
          id          = "throttled"
          label       = "Throttled table requests"
          expression  = "FILL(reads, 0) + FILL(writes, 0)"
          return_data = true
        },
      ]
    }
  }
}

run "every_shape" {
  command = plan

  assert {
    condition     = length(aws_cloudwatch_metric_alarm.this) == 11 && output.effective_settings.alarm_count == 11
    error_message = "one alarm per entry"
  }
  assert {
    condition     = output.alarm_names["unhealthy_hosts"] == "alrm-useast2-demo-unhealthy-hosts-dev" && length(output.alarm_names) == 11
    error_message = "names by key"
  }
  assert {
    condition = alltrue([
      for key, a in aws_cloudwatch_metric_alarm.this :
      a.actions_enabled == true && a.alarm_actions == toset(["arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alarms-dev"]) && length(coalesce(a.ok_actions, toset([]))) == 0
    ])
    error_message = "alarm actions always on, no OK actions by default"
  }
  assert {
    condition = alltrue([
      for key, a in aws_cloudwatch_metric_alarm.this :
      a.comparison_operator == var.alarms[key].comparison_operator && a.threshold == var.alarms[key].threshold &&
      a.evaluation_periods == var.alarms[key].evaluation_periods && a.treat_missing_data == var.alarms[key].treat_missing_data &&
      a.alarm_description == var.alarms[key].description
    ])
    error_message = "evaluation settings from the entry"
  }
  assert {
    condition = alltrue([
      for key, a in aws_cloudwatch_metric_alarm.this :
      a.namespace == var.alarms[key].metric.namespace && a.metric_name == var.alarms[key].metric.metric_name &&
      a.statistic == var.alarms[key].metric.statistic && a.period == var.alarms[key].metric.period && length(a.metric_query) == 0
      if key != "table_throttle"
    ])
    error_message = "plain metric fields"
  }
  assert {
    condition     = aws_cloudwatch_metric_alarm.this["unhealthy_hosts"].datapoints_to_alarm == 3 && aws_cloudwatch_metric_alarm.this["elb_5xx"].datapoints_to_alarm == null
    error_message = "datapoints set only when given"
  }
  assert {
    condition = (
      aws_cloudwatch_metric_alarm.this["service_cpu"].dimensions == tomap({ ClusterName = "ecsc-demo", ServiceName = "ecss-demo" }) &&
      aws_cloudwatch_metric_alarm.this["worker_heartbeat"].dimensions == null &&
      aws_cloudwatch_metric_alarm.this["port_allocation"].threshold == 0
    )
    error_message = "two dimensions, no dimensions and threshold 0"
  }
  assert {
    condition = (
      aws_cloudwatch_metric_alarm.this["table_throttle"].metric_name == null &&
      aws_cloudwatch_metric_alarm.this["table_throttle"].namespace == null &&
      length(aws_cloudwatch_metric_alarm.this["table_throttle"].metric_query) == 3 &&
      toset([for q in aws_cloudwatch_metric_alarm.this["table_throttle"].metric_query : q.id if q.return_data]) == toset(["throttled"]) &&
      toset([for q in aws_cloudwatch_metric_alarm.this["table_throttle"].metric_query : q.expression if q.id == "throttled"]) == toset(["FILL(reads, 0) + FILL(writes, 0)"]) &&
      toset(flatten([for q in aws_cloudwatch_metric_alarm.this["table_throttle"].metric_query : [for m in q.metric : "${m.metric_name}:${m.stat}:${m.period}"]])) == toset(["ReadThrottleEvents:Sum:300", "WriteThrottleEvents:Sum:300"])
    )
    error_message = "metric math with two metrics and one returned expression"
  }
}

run "ok_actions_when_given" {
  command = plan

  variables {
    ok_action_arns = ["arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alarms-dev"]
  }

  assert {
    condition     = alltrue([for a in aws_cloudwatch_metric_alarm.this : a.ok_actions == toset(["arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alarms-dev"])])
    error_message = "OK actions from the input"
  }
}
