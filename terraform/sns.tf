# ── SNS topic for order events ────────────────────────────────────────────────

resource "aws_sns_topic" "order_events" {
  name = "${var.project}-${var.environment}-order-events"
  tags = { Project = var.project, Environment = var.environment }
}

# Email subscription for notifications
resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.order_events.arn
  protocol  = "email"
  endpoint  = var.notification_email
}

# Subscribe notify Lambda to SNS
resource "aws_sns_topic_subscription" "notify_lambda" {
  topic_arn = aws_sns_topic.order_events.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.notify.arn

  filter_policy = jsonencode({
    event_type = ["ORDER_CONFIRMED", "ORDER_FAILED"]
  })
}

resource "aws_sns_topic_subscription" "save_dynamo_lambda" {
  topic_arn = aws_sns_topic.order_events.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.save_dynamo.arn
}

resource "aws_sns_topic_subscription" "save_s3_lambda" {
  topic_arn = aws_sns_topic.order_events.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.save_s3.arn
}
