# ── 6. review-order (approval API) ───────────────────────────────────────────

data "archive_file" "review_order" {
  type        = "zip"
  source_dir  = "${path.module}/../lambdas/review_order"
  output_path = "${path.module}/zips/review_order.zip"
}

resource "aws_lambda_function" "review_order" {
  function_name    = "${var.project}-${var.environment}-review-order"
  role             = aws_iam_role.lambda_exec.arn
  handler          = "handler.lambda_handler"
  runtime          = local.lambda_runtime
  timeout          = local.lambda_timeout
  filename         = data.archive_file.review_order.output_path
  source_code_hash = data.archive_file.review_order.output_base64sha256

  environment { variables = local.common_env }

  tags = { Project = var.project, Environment = var.environment }
}

# /approvals resource
resource "aws_api_gateway_resource" "approvals" {
  rest_api_id = aws_api_gateway_rest_api.orderflow.id
  parent_id   = aws_api_gateway_rest_api.orderflow.root_resource_id
  path_part   = "approvals"
}

# GET /approvals — list PENDING_REVIEW orders
resource "aws_api_gateway_method" "get_approvals" {
  rest_api_id   = aws_api_gateway_rest_api.orderflow.id
  resource_id   = aws_api_gateway_resource.approvals.id
  http_method   = "GET"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "get_approvals" {
  rest_api_id             = aws_api_gateway_rest_api.orderflow.id
  resource_id             = aws_api_gateway_resource.approvals.id
  http_method             = aws_api_gateway_method.get_approvals.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.review_order.invoke_arn
}

# POST /approvals — approve or reject
resource "aws_api_gateway_method" "post_approvals" {
  rest_api_id   = aws_api_gateway_rest_api.orderflow.id
  resource_id   = aws_api_gateway_resource.approvals.id
  http_method   = "POST"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "post_approvals" {
  rest_api_id             = aws_api_gateway_rest_api.orderflow.id
  resource_id             = aws_api_gateway_resource.approvals.id
  http_method             = aws_api_gateway_method.post_approvals.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.review_order.invoke_arn
}

# OPTIONS /approvals (CORS)
resource "aws_api_gateway_method" "options_approvals" {
  rest_api_id   = aws_api_gateway_rest_api.orderflow.id
  resource_id   = aws_api_gateway_resource.approvals.id
  http_method   = "OPTIONS"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "options_approvals" {
  rest_api_id = aws_api_gateway_rest_api.orderflow.id
  resource_id = aws_api_gateway_resource.approvals.id
  http_method = aws_api_gateway_method.options_approvals.http_method
  type        = "MOCK"
  request_templates = { "application/json" = "{\"statusCode\": 200}" }
}

resource "aws_api_gateway_method_response" "options_approvals_200" {
  rest_api_id = aws_api_gateway_rest_api.orderflow.id
  resource_id = aws_api_gateway_resource.approvals.id
  http_method = aws_api_gateway_method.options_approvals.http_method
  status_code = "200"
  response_parameters = {
    "method.response.header.Access-Control-Allow-Headers" = true
    "method.response.header.Access-Control-Allow-Methods" = true
    "method.response.header.Access-Control-Allow-Origin"  = true
  }
}

resource "aws_api_gateway_integration_response" "options_approvals_200" {
  rest_api_id = aws_api_gateway_rest_api.orderflow.id
  resource_id = aws_api_gateway_resource.approvals.id
  http_method = aws_api_gateway_method.options_approvals.http_method
  status_code = "200"
  response_parameters = {
    "method.response.header.Access-Control-Allow-Headers" = "'Content-Type,X-Amz-Date,Authorization,X-Api-Key'"
    "method.response.header.Access-Control-Allow-Methods" = "'GET,POST,OPTIONS'"
    "method.response.header.Access-Control-Allow-Origin"  = "'*'"
  }
  depends_on = [aws_api_gateway_integration.options_approvals]
}

resource "aws_lambda_permission" "apigw_review" {
  statement_id  = "AllowAPIGatewayInvokeReview"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.review_order.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.orderflow.execution_arn}/*/*"
}
