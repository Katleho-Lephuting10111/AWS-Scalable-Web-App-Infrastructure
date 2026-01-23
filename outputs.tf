# ============================================================================
# TERRAFORM OUTPUTS FOR S3 BUCKET AND CLOUDFRONT DISTRIBUTION
# ============================================================================
# These outputs provide important information for deployment and integration
# ============================================================================

# ============================================================================
# S3 BUCKET OUTPUTS
# ============================================================================

output "s3_bucket_id" {
  description = "The ID of the S3 bucket"
  value       = aws_s3_bucket.frontend_bucket.id
}

output "s3_bucket_arn" {
  description = "The ARN of the S3 bucket"
  value       = aws_s3_bucket.frontend_bucket.arn
}

output "s3_bucket_name" {
  description = "The name of the S3 bucket"
  value       = aws_s3_bucket.frontend_bucket.bucket
}

output "s3_bucket_regional_domain_name" {
  description = "The regional domain name of the S3 bucket"
  value       = aws_s3_bucket.frontend_bucket.bucket_regional_domain_name
}

output "s3_bucket_website_url" {
  description = "The website endpoint URL of the S3 bucket (if static website hosting is enabled)"
  value       = aws_s3_bucket.frontend_bucket.website_endpoint
}

output "s3_bucket_website_domain" {
  description = "The domain of the website endpoint"
  value       = aws_s3_bucket.frontend_bucket.website_domain
}

# ============================================================================
# CLOUDFRONT DISTRIBUTION OUTPUTS
# ============================================================================

output "cloudfront_distribution_id" {
  description = "The ID of the CloudFront distribution"
  value       = aws_cloudfront_distribution.frontend_distribution.id
}

output "cloudfront_distribution_arn" {
  description = "The ARN of the CloudFront distribution"
  value       = aws_cloudfront_distribution.frontend_distribution.arn
}

output "cloudfront_distribution_domain_name" {
  description = "The domain name of the CloudFront distribution"
  value       = aws_cloudfront_distribution.frontend_distribution.domain_name
}

output "cloudfront_distribution_hosted_zone_id" {
  description = "The CloudFront-hosted zone ID"
  value       = aws_cloudfront_distribution.frontend_distribution.hosted_zone_id
}

output "cloudfront_distribution_url" {
  description = "The full URL of the CloudFront distribution"
  value       = "https://${aws_cloudfront_distribution.frontend_distribution.domain_name}"
}

# ============================================================================
# ORIGIN ACCESS CONTROL OUTPUTS
# ============================================================================

output "cloudfront_origin_access_control_id" {
  description = "The ID of the CloudFront Origin Access Control"
  value       = aws_cloudfront_origin_access_control.frontend_oac.id
}

output "cloudfront_origin_access_control_arn" {
  description = "The ARN of the CloudFront Origin Access Control"
  value       = aws_cloudfront_origin_access_control.frontend_oac.arn
}

# ============================================================================
# CACHE AND SECURITY POLICY OUTPUTS
# ============================================================================

output "cloudfront_cache_policy_id" {
  description = "The ID of the CloudFront cache policy"
  value       = aws_cloudfront_cache_policy.frontend_cache.id
}

output "cloudfront_origin_request_policy_id" {
  description = "The ID of the CloudFront origin request policy"
  value       = aws_cloudfront_origin_request_policy.frontend_origin_request.id
}

output "cloudfront_response_headers_policy_id" {
  description = "The ID of the CloudFront response headers policy"
  value       = aws_cloudfront_response_headers_policy.frontend_security.id
}

# ============================================================================
# S3 ACCESS POINT OUTPUTS
# ============================================================================

# Note: S3 Access Point removed due to Terraform self-referential limitation
# Access control is managed via bucket policy in S3.tf

# ============================================================================
# IAM ROLE AND POLICY OUTPUTS
# ============================================================================

output "deployment_role_arn" {
  description = "The ARN of the deployment IAM role"
  value       = aws_iam_role.s3_deployment_role.arn
}

output "deployment_role_name" {
  description = "The name of the deployment IAM role"
  value       = aws_iam_role.s3_deployment_role.name
}

output "deployment_policy_arn" {
  description = "The ARN of the deployment IAM policy"
  value       = aws_iam_policy.s3_deployment_policy.arn
}

output "developer_policy_arn" {
  description = "The ARN of the developer IAM policy"
  value       = aws_iam_policy.developer_s3_policy.arn
}

output "developer_group_name" {
  description = "The name of the developers IAM group"
  value       = aws_iam_group.developers.name
}

# ============================================================================
# CONVENIENCE OUTPUTS FOR DEPLOYMENT
# ============================================================================

output "deployment_instructions" {
  description = "Instructions for deploying to the S3 bucket"
  value = <<-EOT
  
  🚀 DEPLOYMENT INSTRUCTIONS
  ========================================
  
  1. CLOUDFRONT DISTRIBUTION URL:
     ${aws_cloudfront_distribution.frontend_distribution.domain_name}
  
  2. DIRECT S3 URL (not recommended for production):
     http://${aws_s3_bucket.frontend_bucket.website_endpoint}
  
  3. AWS CLI COMMANDS:
  
     # Upload files to S3:
     aws s3 sync ./build/ s3://${aws_s3_bucket.frontend_bucket.bucket} --acl public-read
  
     # Invalidate CloudFront cache:
     aws cloudfront create-invalidation --distribution-id ${aws_cloudfront_distribution.frontend_distribution.id} --paths "/*"
  
  4. TERRAFORM DEPLOYMENT ROLE:
     Role ARN: ${aws_iam_role.s3_deployment_role.arn}
  
  5. FOR CI/CD PIPELINE:
     Use the deployment role ARN for AWS credentials in your pipeline.
     Don't forget to create CloudFront cache invalidations after deployments.
  
  ========================================
  EOT
}

output "security_configuration_summary" {
  description = "Summary of security configurations applied"
  value = <<-EOT
  
  🔒 SECURITY CONFIGURATION SUMMARY
  ========================================
  
  ✅ S3 BUCKET SECURITY:
     - Private ACL (public access blocked at bucket level)
     - Server-side encryption: AES-256
     - Bucket policy: Only CloudFront OAC can read objects
     - All public access blocked except via CloudFront
  
  ✅ CLOUDFRONT SECURITY:
     - HTTPS only (HTTP redirects to HTTPS)
     - HSTS enabled (1 year max age)
     - X-Frame-Options: DENY
     - X-Content-Type-Options: nosniff
     - Referrer-Policy: strict-origin-when-cross-origin
  
  ✅ IAM SECURITY:
     - Least privilege: Only required permissions granted
     - Separate policies for deployment vs developers
     - Developers cannot delete in production
     - Access restricted to specific role/group
  
  ✅ NETWORK SECURITY:
     - Origin Access Control (OAC) for secure S3 access
     - No public S3 access (only through CloudFront)
     - Secure transport required (HTTPS only)
  
  ========================================
  EOT
}

output "cost_optimization_summary" {
  description = "Summary of cost optimization settings"
  value = <<-EOT
  
  💰 COST OPTIMIZATION SUMMARY
  ========================================
  
  ✅ CLOUDFRONT:
     - Price Class: ${var.cloudfront_price_class} (North America & Europe)
     - Cache TTL: Default ${var.cache_ttl_default}s, Max ${var.cache_ttl_max}s
  
  ✅ S3 STORAGE:
     - Versioning: Disabled (saves storage costs)
     - Lifecycle rules: Available (commented out)
     - Encryption: AES-256 (no additional charge)
  
  ✅ OPTIMIZATION TIPS:
     - Enable versioning only if needed for compliance
     - Use CloudFront to reduce S3 data transfer costs
     - Consider lifecycle rules for long-term storage
     - Monitor with CloudWatch metrics
  
  ========================================
  EOT
}

output "all_resources_summary" {
  description = "Complete summary of all created resources"
  value = <<-EOT
  
  📋 COMPLETE RESOURCE SUMMARY
  ========================================
  
  🌐 S3 BUCKET:
     - Name: ${aws_s3_bucket.frontend_bucket.bucket}
     - Region: ${var.aws_region}
     - Type: Private with CloudFront OAC
  
  ☁️  CLOUDFRONT DISTRIBUTION:
     - Domain: ${aws_cloudfront_distribution.frontend_distribution.domain_name}
     - Status: Enabled
     - Price Class: ${var.cloudfront_price_class}
  
  🔐 IAM RESOURCES:
     - Deployment Role: ${aws_iam_role.s3_deployment_role.name}
     - Deployment Policy: ${aws_iam_policy.s3_deployment_policy.name}
     - Developer Policy: ${aws_iam_policy.developer_s3_policy.name}
     - Developer Group: ${aws_iam_group.developers.name}
  
  📊 POLICIES CREATED:
     - CloudFront Cache Policy
     - CloudFront Origin Request Policy
     - CloudFront Response Headers Policy
  
  ========================================
  TOTAL RESOURCES: 10+
  ========================================
  EOT
}

# ============================================================================
# LAMBDA BACKEND OUTPUTS
# ============================================================================

output "lambda_function_name" {
  description = "The name of the Lambda function"
  value       = aws_lambda_function.backend.function_name
}

output "lambda_function_arn" {
  description = "The ARN of the Lambda function"
  value       = aws_lambda_function.backend.arn
}

output "lambda_function_runtime" {
  description = "The runtime of the Lambda function"
  value       = aws_lambda_function.backend.runtime
}

output "lambda_function_memory_size" {
  description = "The memory size of the Lambda function in MB"
  value       = aws_lambda_function.backend.memory_size
}

output "lambda_function_timeout" {
  description = "The timeout of the Lambda function in seconds"
  value       = aws_lambda_function.backend.timeout
}

output "lambda_role_arn" {
  description = "The ARN of the Lambda execution role"
  value       = aws_iam_role.lambda_role.arn
}

output "lambda_role_name" {
  description = "The name of the Lambda execution role"
  value       = aws_iam_role.lambda_role.name
}

output "lambda_log_group_name" {
  description = "The name of the Lambda CloudWatch log group"
  value       = aws_cloudwatch_log_group.lambda_log_group.name
}

# ============================================================================
# API GATEWAY OUTPUTS
# ============================================================================

output "api_gateway_api_id" {
  description = "The ID of the API Gateway"
  value       = aws_apigatewayv2_api.backend_api.id
}

output "api_gateway_api_arn" {
  description = "The ARN of the API Gateway"
  value       = aws_apigatewayv2_api.backend_api.arn
}

output "api_gateway_api_endpoint" {
  description = "The endpoint URL of the API Gateway"
  value       = aws_apigatewayv2_api.backend_api.api_endpoint
}

output "api_gateway_invoke_url" {
  description = "The invoke URL of the API Gateway stage"
  value       = "https://${aws_apigatewayv2_api.backend_api.id}.execute-api.${var.aws_region}.amazonaws.com/${var.environment}"
}

output "api_gateway_stage_name" {
  description = "The name of the API Gateway stage"
  value       = aws_apigatewayv2_stage.backend_stage.name
}

output "api_gateway_log_group_name" {
  description = "The name of the API Gateway CloudWatch log group"
  value       = aws_cloudwatch_log_group.api_gateway_log_group.name
}

# ============================================================================
# BACKEND API USAGE OUTPUTS
# ============================================================================

output "backend_api_endpoints" {
  description = "All available API endpoints"
  value = <<-EOT
  
  🌐 BACKEND API ENDPOINTS
  ========================================
  
  Base URL: https://${aws_apigatewayv2_api.backend_api.id}.execute-api.${var.aws_region}.amazonaws.com/${var.environment}
  
  Health Check:
  - GET /api/health
  
  Users:
  - GET /api/users
  - GET /api/users/{id}
  - POST /api/users
  - GET /api/users/{id}/potential-matches
  - GET /api/users/{id}/matches
  
  Swipes:
  - POST /api/swipe
  
  ========================================
  EOT
}

output "frontend_integration_instructions" {
  description = "Instructions for integrating frontend with backend API"
  value = <<-EOT
  
  🔗 FRONTEND INTEGRATION INSTRUCTIONS
  ========================================
  
  1. Update your frontend JavaScript to use the new API:
  
     const API_BASE_URL = "https://${aws_apigatewayv2_api.backend_api.id}.execute-api.${var.aws_region}.amazonaws.com/${var.environment}";
  
  2. Example API calls:
  
     // Fetch all users
     fetch(API_BASE_URL + '/api/users')
       .then(response => response.json())
       .then(data => console.log(data));
  
     // Create a new user
     fetch(API_BASE_URL + '/api/users', {
       method: 'POST',
       headers: { 'Content-Type': 'application/json' },
       body: JSON.stringify({
         name: "John Doe",
         type: "farmer",
         location: "Johannesburg",
         experience: 5,
         pitch: "Organic farming expert"
       })
     });
  
  3. Test the API:
     curl https://${aws_apigatewayv2_api.backend_api.id}.execute-api.${var.aws_region}.amazonaws.com/${var.environment}/api/health
  
  ========================================
  EOT
}

output "deployment_instructions_lambda" {
  description = "Instructions for deploying updates to Lambda"
  value = <<-EOT
  
  🚀 LAMBDA DEPLOYMENT INSTRUCTIONS
  ========================================
  
  1. TO UPDATE THE LAMBDA FUNCTION:
  
     # Make changes to source files
     # Then run:
     terraform apply -replace=aws_lambda_function.backend
  
  2. TO VIEW LOGS:
  
     # View CloudWatch logs for Lambda
     aws logs describe-log-groups --log-group-name-prefix "/aws/lambda/masakhane-backend"
  
     # Tail logs in real-time
     aws logs tail /aws/lambda/masakhane-backend-${var.environment} --follow
  
  3. TO TEST LOCALLY:
  
     # Install AWS SAM CLI
     # Then run:
     sam local invoke
  
  4. TO INCREASE MEMORY/TIMEOUT:
  
     # Update variables.tf
     terraform apply
  
  ========================================
  EOT
}

output "backend_architecture_summary" {
  description = "Summary of the backend architecture"
  value = <<-EOT
  
  🏗️  BACKEND ARCHITECTURE SUMMARY
  ========================================
  
  📊 LAMBDA FUNCTION:
     - Name: ${aws_lambda_function.backend.function_name}
     - Runtime: ${aws_lambda_function.backend.runtime}
     - Memory: ${aws_lambda_function.backend.memory_size}MB
     - Timeout: ${aws_lambda_function.backend.timeout}s
  
  🔗 API GATEWAY:
     - Type: HTTP API v2
     - Protocol: HTTP
     - CORS: Enabled
     - Stage: ${var.environment}
  
  🔐 SECURITY:
     - IAM Role: ${aws_iam_role.lambda_role.name}
     - DynamoDB Access: Read/Write
     - CloudWatch Logs: Enabled
  
  📈 SCALABILITY:
     - Automatic scaling (Lambda)
     - Pay-per-use pricing
     - No server management
  
  💰 COST OPTIMIZATION:
     - Node.js 20.x runtime
     - 512MB memory
     - 30 second timeout
     - 14-day log retention
  
  ========================================
  EOT
}

