locals {
  lambda_runtime = "python3.12"
  lambda_timeout = 30
  common_env = {
    ORDERS_TABLE    = aws_dynamodb_table.orders.name
    ORDERS_QUEUE    = aws_sqs_queue.orders.url
    ORDERS_BUCKET   = aws_s3_bucket.orders.id
    SNS_TOPIC_ARN   = aws_sns_topic.order_events.arn
    ENVIRONMENT     = var.environment
  }
}

# ── 1. ingest-order ───────────────────────────────────────────────────────────
resource "aws_lambda_function" "ingest_order" {
  function_name    = "${var.project}-${var.environment}-ingest-order"
  role             = aws_iam_role.lambda_exec.arn
  handler          = "handler.lambda_handler"
  runtime          = local.lambda_runtime
  timeout          = local.lambda_timeout
  filename         = data.archive_file.ingest_order.output_path
  source_code_hash = data.archive_file.ingest_order.output_base64sha256

  environment { variables = local.common_env }

  dead_letter_config { target_arn = aws_sqs_queue.orders_dlq.arn }

  tags = { Project = var.project, Environment = var.environment }
}

# ── 2. process-order (triggered by SQS) ──────────────────────────────────────
resource "aws_lambda_function" "process_order" {
  function_name    = "${var.project}-${var.environment}-process-order"
  role             = aws_iam_role.lambda_exec.arn
  handler          = "handler.lambda_handler"
  runtime          = local.lambda_runtime
  timeout          = local.lambda_timeout
  filename         = data.archive_file.process_order.output_path
  source_code_hash = data.archive_file.process_order.output_base64sha256

  environment { variables = local.common_env }

  tags = { Project = var.project, Environment = var.environment }
}

# SQS → Lambda event source mapping
resource "aws_lambda_event_source_mapping" "sqs_to_process" {
  event_source_arn                   = aws_sqs_queue.orders.arn
  function_name                      = aws_lambda_function.process_order.arn
  batch_size                         = 5
  maximum_batching_window_in_seconds = 10

  function_response_types = ["ReportBatchItemFailures"]  # partial batch failure
}

# ── 3. save-to-dynamo (SNS subscriber) ───────────────────────────────────────
resource "aws_lambda_function" "save_dynamo" {
  function_name    = "${var.project}-${var.environment}-save-dynamo"
  role             = aws_iam_role.lambda_exec.arn
  handler          = "handler.lambda_handler"
  runtime          = local.lambda_runtime
  timeout          = local.lambda_timeout
  filename         = data.archive_file.save_dynamo.output_path
  source_code_hash = data.archive_file.save_dynamo.output_base64sha256

  environment { variables = local.common_env }

  tags = { Project = var.project, Environment = var.environment }
}

# Allow SNS to invoke save_dynamo
resource "aws_lambda_permission" "sns_save_dynamo" {
  statement_id  = "AllowSNSInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.save_dynamo.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.order_events.arn
}

# ── 4. save-to-s3 (SNS subscriber) ───────────────────────────────────────────
resource "aws_lambda_function" "save_s3" {
  function_name    = "${var.project}-${var.environment}-save-s3"
  role             = aws_iam_role.lambda_exec.arn
  handler          = "handler.lambda_handler"
  runtime          = local.lambda_runtime
  timeout          = local.lambda_timeout
  filename         = data.archive_file.save_s3.output_path
  source_code_hash = data.archive_file.save_s3.output_base64sha256

  environment { variables = local.common_env }

  tags = { Project = var.project, Environment = var.environment }
}

resource "aws_lambda_permission" "sns_save_s3" {
  statement_id  = "AllowSNSInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.save_s3.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.order_events.arn
}

# ── 5. notify (SNS subscriber) ────────────────────────────────────────────────
resource "aws_lambda_function" "notify" {
  function_name    = "${var.project}-${var.environment}-notify"
  role             = aws_iam_role.lambda_exec.arn
  handler          = "handler.lambda_handler"
  runtime          = local.lambda_runtime
  timeout          = local.lambda_timeout
  filename         = data.archive_file.notify.output_path
  source_code_hash = data.archive_file.notify.output_base64sha256

  environment { variables = local.common_env }

  tags = { Project = var.project, Environment = var.environment }
}

resource "aws_lambda_permission" "sns_notify" {
  statement_id  = "AllowSNSInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.notify.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.order_events.arn
}
