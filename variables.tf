# ============================================================================
# AWS CORE VARIABLES
# ============================================================================

variable "aws_region" {
  description = "AWS region for resource deployment"
  type        = string
  default     = "eu-west-1"
}

variable "aws_account_id" {
  description = "AWS account ID for IAM policies and ARNs"
  type        = string
  default     = "123456789012"  # Replace with your actual AWS account ID
}

variable "project_name" {
  description = "Name of the project for resource naming"
  type        = string
  default     = "AWS-ScaleableWebapp"
}

# ============================================================================
# ENVIRONMENT VARIABLES
# ============================================================================

variable "environment" {
  description = "Deployment environment (dev, staging, production)"
  type        = string
  default     = "production"
  validation {
    condition     = contains(["dev", "staging", "production"], var.environment)
    error_message = "Environment must be one of: dev, staging, production"
  }
}

variable "user_id" {
  description = "User ID for resource naming (ensures unique bucket names)"
  type        = string
  default     = "user1"
}

# ============================================================================
# DEPLOYMENT VARIABLES
# ============================================================================

variable "deployment_user_arn" {
  description = "ARN of the deployment user/role for IAM policies"
  type        = string
  default     = "arn:aws:iam::123456789012:user/deployment-user"
}

# ============================================================================
# GITHUB ACTIONS VARIABLES (Optional)
# ============================================================================

variable "github_repo_path" {
  description = "GitHub repository path for OIDC authentication (format: owner/repo)"
  type        = string
  default     = "your-org/your-repo"
}

# ============================================================================
# GITLAB CI VARIABLES (Optional)
# ============================================================================

variable "gitlab_oidc_provider" {
  description = "GitLab OIDC provider URL"
  type        = string
  default     = "gitlab.com"
}

# ============================================================================
# S3 BUCKET VARIABLES
# ============================================================================

variable "bucket_versioning_enabled" {
  description = "Enable versioning for S3 bucket (set to true if needed)"
  type        = bool
  default     = false
}

variable "lifecycle_rules_enabled" {
  description = "Enable lifecycle rules for cost optimization"
  type        = bool
  default     = false
}

# ============================================================================
# CLOUDFRONT VARIABLES
# ============================================================================

variable "cloudfront_price_class" {
  description = "CloudFront price class for cost optimization"
  type        = string
  default     = "PriceClass_100"  # North America and Europe only
  validation {
    condition     = contains(["PriceClass_100", "PriceClass_200", "PriceClass_All"], var.cloudfront_price_class)
    error_message = "Price class must be one of: PriceClass_100, PriceClass_200, PriceClass_All"
  }
}

variable "cache_ttl_default" {
  description = "Default cache TTL in seconds (86400 = 1 day)"
  type        = number
  default     = 86400
}

variable "cache_ttl_max" {
  description = "Maximum cache TTL in seconds (31536000 = 1 year)"
  type        = number
  default     = 31536000
}

# ============================================================================
# SECURITY VARIABLES
# ============================================================================

variable "encryption_enabled" {
  description = "Enable server-side encryption for S3"
  type        = bool
  default     = true
}

variable "hsts_enabled" {
  description = "Enable HSTS (HTTP Strict Transport Security)"
  type        = bool
  default     = true
}

variable "hsts_max_age" {
  description = "HSTS max age in seconds (31536000 = 1 year)"
  type        = number
  default     = 31536000
}

# ============================================================================
# COST OPTIMIZATION VARIABLES
# ============================================================================

variable "lifecycle_transition_days_ia" {
  description = "Days before transitioning to Infrequent Access storage"
  type        = number
  default     = 30
}

variable "lifecycle_transition_days_glacier" {
  description = "Days before transitioning to Glacier storage"
  type        = number
  default     = 90
}

variable "lifecycle_expiration_days" {
  description = "Days before deleting objects"
  type        = number
  default     = 365
}

# ============================================================================
# LAMBDA VARIABLES
# ============================================================================

variable "lambda_runtime" {
  description = "Lambda function runtime"
  type        = string
  default     = "nodejs20.x"
  validation {
    condition     = contains(["nodejs18.x", "nodejs20.x", "nodejs22.x"], var.lambda_runtime)
    error_message = "Runtime must be one of: nodejs18.x, nodejs20.x, nodejs22.x"
  }
}

variable "lambda_memory_size" {
  description = "Lambda function memory size in MB"
  type        = number
  default     = 512
  validation {
    condition     = var.lambda_memory_size >= 128 && var.lambda_memory_size <= 10240
    error_message = "Memory size must be between 128 and 10240 MB"
  }
}

variable "lambda_timeout" {
  description = "Lambda function timeout in seconds"
  type        = number
  default     = 30
  validation {
    condition     = var.lambda_timeout >= 1 && var.lambda_timeout <= 900
    error_message = "Timeout must be between 1 and 900 seconds (15 minutes)"
  }
}

variable "lambda_log_retention_days" {
  description = "CloudWatch log retention in days"
  type        = number
  default     = 14
  validation {
    condition     = var.lambda_log_retention_days >= 1 && var.lambda_log_retention_days <= 3653
    error_message = "Log retention must be between 1 and 3653 days"
  }
}

variable "api_gateway_stage_name" {
  description = "API Gateway stage name"
  type        = string
  default     = "production"
}

variable "enable_api_gateway_access_logs" {
  description = "Enable API Gateway access logging"
  type        = bool
  default     = true
}
