resource "aws_dynamodb_table" "orders" {
  name         = "${var.project}-${var.environment}-orders"
  billing_mode = "PAY_PER_REQUEST"   # no capacity planning needed for dev
  hash_key     = "order_id"
  range_key    = "created_at"

  attribute {
    name = "order_id"
    type = "S"
  }

  attribute {
    name = "created_at"
    type = "S"
  }

  attribute {
    name = "status"
    type = "S"
  }

  # GSI to query orders by status
  global_secondary_index {
    name            = "status-index"
    hash_key        = "status"
    range_key       = "created_at"
    projection_type = "ALL"
  }

  ttl {
    attribute_name = "ttl"
    enabled        = true
  }

  tags = { Project = var.project, Environment = var.environment }
}
