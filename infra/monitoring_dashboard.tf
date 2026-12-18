locals {
  api_web_dimensions = {
    FunctionName = awscc_lambda_web_function.api.function_name
    EndpointName = awscc_lambda_web_function_endpoint.api.endpoint_name
  }

  dashboard_widgets = [
    {
      type   = "metric"
      x      = 0
      y      = 0
      width  = 8
      height = 6
      properties = {
        title  = "API requests"
        region = var.aws_region
        view   = "timeSeries"
        stat   = "Sum"
        period = 300
        metrics = [
          ["AWS/Lambda/Web", "ExecutedRequests", "FunctionName", local.api_web_dimensions.FunctionName, "EndpointName", local.api_web_dimensions.EndpointName],
        ]
      }
    },
    {
      type   = "metric"
      x      = 8
      y      = 0
      width  = 8
      height = 6
      properties = {
        title  = "API 4xx / 5xx responses"
        region = var.aws_region
        view   = "timeSeries"
        stat   = "Sum"
        period = 300
        metrics = [
          ["AWS/Lambda/Web", "HTTPResponseStatusClass4XX", "FunctionName", local.api_web_dimensions.FunctionName, "EndpointName", local.api_web_dimensions.EndpointName],
          ["AWS/Lambda/Web", "HTTPResponseStatusClass5XX", "FunctionName", local.api_web_dimensions.FunctionName, "EndpointName", local.api_web_dimensions.EndpointName],
        ]
      }
    },
    {
      type   = "metric"
      x      = 16
      y      = 0
      width  = 8
      height = 6
      properties = {
        title  = "API concurrent requests"
        region = var.aws_region
        view   = "timeSeries"
        stat   = "Maximum"
        period = 300
        metrics = [
          ["AWS/Lambda/Web", "EnvironmentConcurrentRequests", "FunctionName", local.api_web_dimensions.FunctionName],
        ]
      }
    },
    {
      type   = "log"
      x      = 0
      y      = 6
      width  = 12
      height = 6
      properties = {
        title  = "API cold starts (init duration ms)"
        region = var.aws_region
        view   = "timeSeries"
        query  = <<-EOT
          SOURCE '${aws_cloudwatch_log_group.api_web.name}'
          | filter type = "platform.initReport"
          | stats count(*) as coldStarts, avg(record.metrics.totalDurationMs) as avgInitMs, max(record.metrics.totalDurationMs) as maxInitMs by bin(1h)
        EOT
      }
    },
    {
      type   = "log"
      x      = 12
      y      = 6
      width  = 12
      height = 6
      properties = {
        title  = "Created integrations"
        region = var.aws_region
        view   = "timeSeries"
        query  = <<-EOT
          SOURCE '${aws_cloudwatch_log_group.api_web.name}'
          | filter message like /Creating new integration with label/
          | stats count(*) as created by bin(1h)
        EOT
      }
    },
    {
      type   = "metric"
      x      = 0
      y      = 12
      width  = 8
      height = 6
      properties = {
        title  = "Webhook queue throughput"
        region = var.aws_region
        view   = "timeSeries"
        stat   = "Sum"
        period = 300
        metrics = [
          ["AWS/SQS", "NumberOfMessagesSent", "QueueName", aws_sqs_queue.webhook_events.name],
          ["AWS/SQS", "NumberOfMessagesDeleted", "QueueName", aws_sqs_queue.webhook_events.name],
        ]
      }
    },
    {
      type   = "metric"
      x      = 8
      y      = 12
      width  = 8
      height = 6
      properties = {
        title  = "Webhook queue backlog"
        region = var.aws_region
        view   = "timeSeries"
        stat   = "Maximum"
        period = 300
        metrics = [
          ["AWS/SQS", "ApproximateNumberOfMessagesVisible", "QueueName", aws_sqs_queue.webhook_events.name, { label = "queue" }],
          ["AWS/SQS", "ApproximateNumberOfMessagesVisible", "QueueName", aws_sqs_queue.webhook_events_dlq.name, { label = "DLQ" }],
        ]
      }
    },
    {
      type   = "log"
      x      = 16
      y      = 12
      width  = 8
      height = 6
      properties = {
        title  = "Imported events per integration"
        region = var.aws_region
        view   = "timeSeries"
        query  = <<-EOT
          SOURCE '${aws_cloudwatch_log_group.worker.name}'
          | filter message like /Inserting event for integration/
          | parse message "Inserting event for integration *, event type *" as integrationId, eventType
          | stats count(*) as events by bin(1h), integrationId
        EOT
      }
    },
    {
      type   = "metric"
      x      = 0
      y      = 18
      width  = 8
      height = 6
      properties = {
        title   = "Lambda errors"
        region  = var.aws_region
        view    = "timeSeries"
        stacked = true
        stat    = "Sum"
        period  = 300
        metrics = [
          for name, lambda in local.monitored_lambda_alarm_config :
          ["AWS/Lambda", "Errors", "FunctionName", lambda.function_name, { label = name }]
        ]
      }
    },
    {
      type   = "metric"
      x      = 8
      y      = 18
      width  = 8
      height = 6
      properties = {
        title  = "Lambda duration p95"
        region = var.aws_region
        view   = "timeSeries"
        stat   = "p95"
        period = 300
        metrics = [
          for name, lambda in local.monitored_lambda_alarm_config :
          ["AWS/Lambda", "Duration", "FunctionName", lambda.function_name, { label = name }]
        ]
      }
    },
    {
      type   = "metric"
      x      = 16
      y      = 18
      width  = 8
      height = 6
      properties = {
        title  = "Lambda invocations"
        region = var.aws_region
        view   = "timeSeries"
        stat   = "Sum"
        period = 300
        metrics = [
          for name, lambda in local.monitored_lambda_alarm_config :
          ["AWS/Lambda", "Invocations", "FunctionName", lambda.function_name, { label = name }]
        ]
      }
    },
    {
      type   = "metric"
      x      = 0
      y      = 24
      width  = 8
      height = 6
      properties = {
        title  = "Aurora CPU utilization"
        region = var.aws_region
        view   = "timeSeries"
        stat   = "Average"
        period = 300
        metrics = [
          ["AWS/RDS", "CPUUtilization", "DBClusterIdentifier", module.db.cluster_id],
        ]
      }
    },
    {
      type   = "metric"
      x      = 8
      y      = 24
      width  = 8
      height = 6
      properties = {
        title  = "Aurora connections"
        region = var.aws_region
        view   = "timeSeries"
        stat   = "Average"
        period = 300
        metrics = [
          ["AWS/RDS", "DatabaseConnections", "DBClusterIdentifier", module.db.cluster_id],
        ]
      }
    },
    {
      type   = "metric"
      x      = 16
      y      = 24
      width  = 8
      height = 6
      properties = {
        title  = "Aurora freeable memory"
        region = var.aws_region
        view   = "timeSeries"
        stat   = "Minimum"
        period = 300
        metrics = [
          for instance in module.db.cluster_members :
          ["AWS/RDS", "FreeableMemory", "DBInstanceIdentifier", instance]
        ]
      }
    },
    {
      type   = "metric"
      x      = 0
      y      = 30
      width  = 24
      height = 6
      properties = {
        title  = "UI CloudFront error rate (%)"
        region = "us-east-1"
        view   = "timeSeries"
        stat   = "Average"
        period = 300
        metrics = [
          ["AWS/CloudFront", "4xxErrorRate", "DistributionId", aws_cloudfront_distribution.this.id, "Region", "Global"],
          ["AWS/CloudFront", "5xxErrorRate", "DistributionId", aws_cloudfront_distribution.this.id, "Region", "Global"],
        ]
      }
    },
  ]
}

resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "GitGazer"
  dashboard_body = jsonencode({ widgets = local.dashboard_widgets })
}
