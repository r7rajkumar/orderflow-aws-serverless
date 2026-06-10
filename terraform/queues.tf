# ── Dead-letter queue (must exist before main queue) ─────────────────────────

resource "aws_sqs_queue" "orders_dlq" {
  name                      = "${var.project}-${var.environment}-orders-dlq"
  message_retention_seconds = 1209600  # 14 days
  tags = { Project = var.project, Environment = var.environment }
}

# ── Main orders queue ─────────────────────────────────────────────────────────

resource "aws_sqs_queue" "orders" {
  name                       = "${var.project}-${var.environment}-orders"
  visibility_timeout_seconds = 60      # must be >= Lambda timeout
  message_retention_seconds  = 86400   # 1 day
  receive_wait_time_seconds  = 20      # long polling

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.orders_dlq.arn
    maxReceiveCount     = 3            # 3 failures → DLQ
  })

  tags = { Project = var.project, Environment = var.environment }
}

# Allow SNS to send to SQS (needed if you ever want SNS → SQS)
resource "aws_sqs_queue_policy" "orders" {
  queue_url = aws_sqs_queue.orders.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "sns.amazonaws.com" }
      Action    = "sqs:SendMessage"
      Resource  = aws_sqs_queue.orders.arn
    }]
  })
}
