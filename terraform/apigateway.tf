# ── REST API ──────────────────────────────────────────────────────────────────


resource "aws_api_gateway_rest_api" "orderflow" {
  name        = "${var.project}-${var.environment}"
  description = "OrderFlow API"

  tags = { Project = var.project, Environment = var.environment }
}

# /orders resource
resource "aws_api_gateway_resource" "orders" {
  rest_api_id = aws_api_gateway_rest_api.orderflow.id
  parent_id   = aws_api_gateway_rest_api.orderflow.root_resource_id
  path_part   = "orders"
}

# POST /orders
resource "aws_api_gateway_method" "post_orders" {
  rest_api_id   = aws_api_gateway_rest_api.orderflow.id
  resource_id   = aws_api_gateway_resource.orders.id
  http_method   = "POST"
  authorization = "NONE"   # swap to AWS_IAM or API key for prod
}

resource "aws_api_gateway_integration" "post_orders" {
  rest_api_id             = aws_api_gateway_rest_api.orderflow.id
  resource_id             = aws_api_gateway_resource.orders.id
  http_method             = aws_api_gateway_method.post_orders.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.ingest_order.invoke_arn
}

# GET /orders
resource "aws_api_gateway_method" "get_orders" {
  rest_api_id   = aws_api_gateway_rest_api.orderflow.id
  resource_id   = aws_api_gateway_resource.orders.id
  http_method   = "GET"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "get_orders" {
  rest_api_id             = aws_api_gateway_rest_api.orderflow.id
  resource_id             = aws_api_gateway_resource.orders.id
  http_method             = aws_api_gateway_method.get_orders.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.ingest_order.invoke_arn
}

# OPTIONS /orders (CORS preflight)
resource "aws_api_gateway_method" "options_orders" {
  rest_api_id   = aws_api_gateway_rest_api.orderflow.id
  resource_id   = aws_api_gateway_resource.orders.id
  http_method   = "OPTIONS"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "options_orders" {
  rest_api_id = aws_api_gateway_rest_api.orderflow.id
  resource_id = aws_api_gateway_resource.orders.id
  http_method = aws_api_gateway_method.options_orders.http_method
  type        = "MOCK"
  request_templates = { "application/json" = "{\"statusCode\": 200}" }
}

resource "aws_api_gateway_method_response" "options_200" {
  rest_api_id = aws_api_gateway_rest_api.orderflow.id
  resource_id = aws_api_gateway_resource.orders.id
  http_method = aws_api_gateway_method.options_orders.http_method
  status_code = "200"
  response_parameters = {
    "method.response.header.Access-Control-Allow-Headers" = true
    "method.response.header.Access-Control-Allow-Methods" = true
    "method.response.header.Access-Control-Allow-Origin"  = true
  }
}

resource "aws_api_gateway_integration_response" "options_200" {
  rest_api_id = aws_api_gateway_rest_api.orderflow.id
  resource_id = aws_api_gateway_resource.orders.id
  http_method = aws_api_gateway_method.options_orders.http_method
  status_code = "200"
  response_parameters = {
    "method.response.header.Access-Control-Allow-Headers" = "'Content-Type,X-Amz-Date,Authorization,X-Api-Key'"
    "method.response.header.Access-Control-Allow-Methods" = "'GET,POST,OPTIONS'"
    "method.response.header.Access-Control-Allow-Origin"  = "'*'"
  }
  depends_on = [aws_api_gateway_integration.options_orders]
}

# Deploy the API — triggers force a new deployment when routes/integrations change
resource "aws_api_gateway_deployment" "orderflow" {
  rest_api_id = aws_api_gateway_rest_api.orderflow.id

  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_resource.orders.id,
      aws_api_gateway_method.get_orders.id,
      aws_api_gateway_method.post_orders.id,
      aws_api_gateway_method.options_orders.id,
      aws_api_gateway_integration.get_orders.id,
      aws_api_gateway_integration.post_orders.id,
      aws_api_gateway_integration.options_orders.id,
      aws_api_gateway_resource.approvals.id,
      aws_api_gateway_method.get_approvals.id,
      aws_api_gateway_method.post_approvals.id,
      aws_api_gateway_method.options_approvals.id,
      aws_api_gateway_integration.get_approvals.id,
      aws_api_gateway_integration.post_approvals.id,
      aws_api_gateway_integration.options_approvals.id,
    ]))
  }

  depends_on = [
    aws_api_gateway_integration.post_orders,
    aws_api_gateway_integration.get_orders,
    aws_api_gateway_integration.options_orders,
    aws_api_gateway_integration.get_approvals,
    aws_api_gateway_integration.post_approvals,
    aws_api_gateway_integration.options_approvals,
  ]

  lifecycle { create_before_destroy = true }
}

resource "aws_api_gateway_stage" "orderflow" {
  deployment_id = aws_api_gateway_deployment.orderflow.id
  rest_api_id   = aws_api_gateway_rest_api.orderflow.id
  stage_name    = var.environment
}

# Allow API Gateway to invoke ingest Lambda
resource "aws_lambda_permission" "apigw_ingest" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ingest_order.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.orderflow.execution_arn}/*/*"
}
