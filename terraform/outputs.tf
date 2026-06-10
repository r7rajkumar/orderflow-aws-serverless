output "api_gateway_url" {
  description = "Base URL for the OrderFlow API"
  value       = aws_api_gateway_stage.orderflow.invoke_url
}

output "orders_queue_url" {
  description = "SQS orders queue URL"
  value       = aws_sqs_queue.orders.url
}

output "orders_dlq_url" {
  description = "SQS dead-letter queue URL"
  value       = aws_sqs_queue.orders_dlq.url
}

output "sns_topic_arn" {
  description = "SNS order-events topic ARN"
  value       = aws_sns_topic.order_events.arn
}

output "dynamodb_table" {
  description = "DynamoDB orders table name"
  value       = aws_dynamodb_table.orders.name
}

output "s3_orders_bucket" {
  description = "S3 orders archive bucket"
  value       = aws_s3_bucket.orders.id
}

output "s3_frontend_bucket" {
  description = "S3 frontend hosting bucket"
  value       = aws_s3_bucket.frontend.id
}

output "frontend_url" {
  description = "Frontend static site URL"
  value       = "http://${aws_s3_bucket_website_configuration.frontend.website_endpoint}"
}
