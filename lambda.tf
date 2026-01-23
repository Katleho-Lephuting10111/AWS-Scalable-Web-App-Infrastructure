# ============================================================================
# AWS LAMBDA BACKEND INFRASTRUCTURE
# ============================================================================
# Purpose: Deploy Express.js backend as AWS Lambda function with API Gateway
# Runtime: Node.js 20.x
# Database: DynamoDB tables (already created in main.tf)
# ============================================================================

# ============================================================================
# IAM ROLE FOR LAMBDA FUNCTION
# ============================================================================

resource "aws_iam_role" "lambda_role" {
  name = "masakhane-lambda-role-${var.environment}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name        = "Masakhane Lambda Role"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

# ============================================================================
# IAM POLICIES FOR LAMBDA
# ============================================================================

resource "aws_iam_policy" "lambda_dynamodb_policy" {
  name = "masakhane-lambda-dynamodb-policy-${var.environment}"
  description = "Policy for Lambda to access DynamoDB tables"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # Allow read/write access to MasakhaneUsers table
      {
        Effect = "Allow"
        Action = [
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:UpdateItem",
          "dynamodb:DeleteItem",
          "dynamodb:Scan",
          "dynamodb:Query"
        ]
        Resource = [
          "arn:aws:dynamodb:${var.aws_region}:${var.aws_account_id}:table/MasakhaneUsers",
          "arn:aws:dynamodb:${var.aws_region}:${var.aws_account_id}:table/MasakhaneUsers/index/*"
        ]
      },
      # Allow read/write access to MasakhaneSwipes table
      {
        Effect = "Allow"
        Action = [
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:UpdateItem",
          "dynamodb:DeleteItem",
          "dynamodb:Scan",
          "dynamodb:Query"
        ]
        Resource = [
          "arn:aws:dynamodb:${var.aws_region}:${var.aws_account_id}:table/MasakhaneSwipes",
          "arn:aws:dynamodb:${var.aws_region}:${var.aws_account_id}:table/MasakhaneSwipes/index/*"
        ]
      },
      # Allow read/write access to MasakhaneMatches table
      {
        Effect = "Allow"
        Action = [
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:UpdateItem",
          "dynamodb:DeleteItem",
          "dynamodb:Scan",
          "dynamodb:Query"
        ]
        Resource = [
          "arn:aws:dynamodb:${var.aws_region}:${var.aws_account_id}:table/MasakhaneMatches",
          "arn:aws:dynamodb:${var.aws_region}:${var.aws_account_id}:table/MasakhaneMatches/index/*"
        ]
      }
    ]
  })

  tags = {
    Name        = "Masakhane Lambda DynamoDB Policy"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

resource "aws_iam_policy" "lambda_logging_policy" {
  name = "masakhane-lambda-logging-policy-${var.environment}"
  description = "Policy for Lambda to write CloudWatch logs"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:${var.aws_region}:${var.aws_account_id}:log-group:/aws/lambda/masakhane-backend*"
      }
    ]
  })

  tags = {
    Name        = "Masakhane Lambda Logging Policy"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

# ============================================================================
# ATTACH POLICIES TO LAMBDA ROLE
# ============================================================================

resource "aws_iam_role_policy_attachment" "lambda_dynamodb_attachment" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_dynamodb_policy.arn
}

resource "aws_iam_role_policy_attachment" "lambda_logging_attachment" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_logging_policy.arn
}

resource "aws_iam_role_policy_attachment" "lambda_basic_execution_attachment" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# ============================================================================
# LAMBDA FUNCTION (DEPLOYMENT PACKAGE CREATED DURING TERRAFORM APPLY)
# ============================================================================

# Create deployment package first
resource "null_resource" "create_deployment_package" {
  triggers = {
    # Rebuild when source files change
    source_hash = "${filemd5("source-repo/server.js")}${filemd5("source-repo/db.js")}${filemd5("source-repo/handler.js")}"
  }

  provisioner "local-exec" {
    command = <<-EOT
      echo "Creating Lambda deployment package..."
      
      # Change to source directory
      cd source-repo
      
      # Install dependencies if node_modules doesn't exist
      if [ ! -d "node_modules" ]; then
        echo "Installing dependencies..."
        npm install --production
      fi
      
      # Create deployment package
      echo "Creating zip file..."
      zip -r ../lambda-deployment.zip handler.js db.js package.json node_modules
      
      echo "Deployment package created: lambda-deployment.zip"
    EOT
    
    interpreter = ["powershell", "-Command"]
  }
}

# Upload to S3
resource "null_resource" "upload_deployment_package" {
  depends_on = [null_resource.create_deployment_package]
  
  triggers = {
    # Rebuild when deployment package changes
    package_hash = fileexists("lambda-deployment.zip") ? filemd5("lambda-deployment.zip") : "initial"
  }

  provisioner "local-exec" {
    command = <<-EOT
      echo "Uploading Lambda deployment package..."
      
      # Create S3 bucket if it doesn't exist
      aws s3 mb s3://masakhane-lambda-deployments-${var.user_id} 2>/dev/null || echo "Bucket already exists"
      
      # Upload to S3
      aws s3 cp lambda-deployment.zip s3://masakhane-lambda-deployments-${var.user_id}/masakhane-backend.zip
      echo "Upload complete"
    EOT
    
    interpreter = ["powershell", "-Command"]
  }
}

# Lambda function with S3 deployment
resource "aws_lambda_function" "backend" {
  # Lambda function configuration
  function_name = "masakhane-backend-${var.environment}"
  role          = aws_iam_role.lambda_role.arn
  handler       = "handler.handler"
  
  # Runtime and execution settings
  runtime = "nodejs20.x"
  timeout = 30
  memory_size = 512
  
  # S3 bucket for deployment package
  s3_bucket = "masakhane-lambda-deployments-${var.user_id}"
  s3_key    = "masakhane-backend.zip"
  
  # VPC configuration (optional - remove if not needed)
  # Note: Lambda needs VPC access if accessing resources in VPC
  # For DynamoDB access, VPC is not required as DynamoDB is a public service
  
  # Environment variables
  environment {
    variables = {
      NODE_ENV  = var.environment
      PORT      = "3000"
      REGION    = var.aws_region
    }
  }

  # Tags
  tags = {
    Name        = "Masakhane Backend Lambda"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

# ============================================================================
# HTTP API GATEWAY
# ============================================================================

resource "aws_apigatewayv2_api" "backend_api" {
  name = "masakhane-backend-api-${var.environment}"
  protocol_type = "HTTP"
  
  # CORS configuration
  cors_configuration {
    allow_headers = [
      "Content-Type",
      "Authorization",
      "X-Requested-With",
      "Accept",
      "Origin"
    ]
    allow_methods = [
      "GET",
      "POST",
      "PUT",
      "DELETE",
      "OPTIONS"
    ]
    allow_origins = ["*"]  # In production, replace with specific origins
    max_age       = 3600
  }

  tags = {
    Name        = "Masakhane Backend API"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

# ============================================================================
# API GATEWAY INTEGRATION WITH LAMBDA
# ============================================================================

resource "aws_apigatewayv2_integration" "lambda_integration" {
  api_id             = aws_apigatewayv2_api.backend_api.id
  integration_type   = "AWS_PROXY"
  integration_uri    = aws_lambda_function.backend.invoke_arn
  payload_format_version = "2.0"
}

# ============================================================================
# API GATEWAY ROUTES
# ============================================================================

# Health check route
resource "aws_apigatewayv2_route" "health" {
  api_id    = aws_apigatewayv2_api.backend_api.id
  route_key = "GET /api/health"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

# Users routes
resource "aws_apigatewayv2_route" "get_users" {
  api_id    = aws_apigatewayv2_api.backend_api.id
  route_key = "GET /api/users"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

resource "aws_apigatewayv2_route" "get_user_by_id" {
  api_id    = aws_apigatewayv2_api.backend_api.id
  route_key = "GET /api/users/{id}"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

resource "aws_apigatewayv2_route" "create_user" {
  api_id    = aws_apigatewayv2_api.backend_api.id
  route_key = "POST /api/users"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

resource "aws_apigatewayv2_route" "get_potential_matches" {
  api_id    = aws_apigatewayv2_api.backend_api.id
  route_key = "GET /api/users/{id}/potential-matches"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

resource "aws_apigatewayv2_route" "get_user_matches" {
  api_id    = aws_apigatewayv2_api.backend_api.id
  route_key = "GET /api/users/{id}/matches"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

# Swipe routes
resource "aws_apigatewayv2_route" "create_swipe" {
  api_id    = aws_apigatewayv2_api.backend_api.id
  route_key = "POST /api/swipe"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

# ============================================================================
# API GATEWAY STAGE
# ============================================================================

resource "aws_apigatewayv2_stage" "backend_stage" {
  api_id        = aws_apigatewayv2_api.backend_api.id
  name          = var.environment
  auto_deploy   = true
  
  # Access logging configuration
  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.api_gateway_log_group.arn
    format = jsonencode({
      requestId         = "$context.requestId"
      ip                = "$context.identity.sourceIp"
      requestTime       = "$context.requestTime"
      httpMethod        = "$context.httpMethod"
      routeKey          = "$context.routeKey"
      status            = "$context.status"
      responseLatency   = "$context.responseLatency"
      integrationLatency = "$context.integrationLatency"
      integrationStatus = "$context.integrationStatus"
      errorMessage      = "$context.error.message"
      errorResponseType = "$context.error.responseType"
      authorizerErrorMessage = "$context.authorizer.error.message"
    })
  }

  tags = {
    Name        = "Masakhane Backend Stage"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

# ============================================================================
# CLOUDWATCH LOG GROUPS
# ============================================================================

resource "aws_cloudwatch_log_group" "lambda_log_group" {
  name              = "/aws/lambda/masakhane-backend-${var.environment}"
  retention_in_days = 14
  
  tags = {
    Name        = "Masakhane Lambda Log Group"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

resource "aws_cloudwatch_log_group" "api_gateway_log_group" {
  name              = "/aws/api_gw/masakhane-backend-${var.environment}"
  retention_in_days = 14
  
  tags = {
    Name        = "Masakhane API Gateway Log Group"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

# ============================================================================
# LAMBDA PERMISSION FOR API GATEWAY
# ============================================================================

resource "aws_lambda_permission" "api_gateway_permission" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.backend.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.backend_api.execution_arn}/*"
}

# ============================================================================
# S3 BUCKET FOR DEPLOYMENT PACKAGES (OPTIONAL)
# ============================================================================

resource "aws_s3_bucket" "lambda_deployments" {
  bucket = "masakhane-lambda-deployments-${var.user_id}"
  
  lifecycle {
    prevent_destroy = false
  }

  tags = {
    Name        = "Masakhane Lambda Deployments"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

resource "aws_s3_bucket_public_access_block" "lambda_deployments_public_access" {
  bucket = aws_s3_bucket.lambda_deployments.id
  
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "lambda_deployments_encryption" {
  bucket = aws_s3_bucket.lambda_deployments.id
  
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# ============================================================================
# NOTES FOR USAGE:
# ============================================================================
#
# 1. To deploy, run: terraform apply
#    - This will create the Lambda function and API Gateway
#    - The deployment package will be created and uploaded automatically
#
# 2. The API will be available at:
#    https://${aws_apigatewayv2_api.backend_api.id}.execute-api.${var.aws_region}.amazonaws.com/${var.environment}
#
# 3. To test the API:
#    curl https://your-api-id.execute-api.region.amazonaws.com/production/api/health
#
# 4. To update the Lambda function after code changes:
#    - Update the source files
#    - Run: terraform apply -replace=aws_lambda_function.backend
#
# 5. To enable VPC access (if needed):
#    - Uncomment the vpc_config block
#    - Add security groups and subnet IDs
#
# ============================================================================

