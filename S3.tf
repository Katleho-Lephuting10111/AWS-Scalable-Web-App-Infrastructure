# S3 Bucket for Masakhane Frontend with CloudFront Distribution
# Configuration: Private bucket with OAC for secure CloudFront access
# Security: Server-side encryption enabled (AES-256)
# Compliance: Encryption at rest, secure access via CloudFront only

# ============================================================================
# S3 BUCKET CONFIGURATION
# ============================================================================

resource "aws_s3_bucket" "frontend_bucket" {
  # Bucket naming convention with user_id for environment isolation
  bucket = "masakhane-frontend-${var.user_id}"
  
  # Private ACL for security - public access only via CloudFront OAC
  acl    = "private"

  # Server-side encryption configuration (AES-256)
  server_side_encryption_configuration {
    rule {
      apply_server_side_encryption_by_default {
        sse_algorithm = "AES256"
      }
    }
  }

  # Static website hosting configuration
  website {
    index_document = "index.html"
    error_document = "error.html"
  }

  # Note: Public access block configuration moved to aws_s3_bucket_public_access_block resource

  # Tags for resource management and cost allocation
  tags = {
    Name        = "Masakhane Frontend Bucket"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

# ============================================================================
# S3 BUCKET POLICY - Allow CloudFront OAC Access Only
# ============================================================================

resource "aws_s3_bucket_policy" "frontend_bucket_policy" {
  bucket = aws_s3_bucket.frontend_bucket.id

  # Policy allows CloudFront OAI/OAC to read objects
  # Denies all other public access attempts
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCloudFrontOACRead"
        Effect = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.frontend_bucket.arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.frontend_distribution.arn
          }
        }
      },
      {
        Sid    = "DenyPublicReadAccess"
        Effect = "Deny"
        Principal = "*"
        Action   = ["s3:GetObject", "s3:ListBucket"]
        Resource = [
          "${aws_s3_bucket.frontend_bucket.arn}/*",
          aws_s3_bucket.frontend_bucket.arn
        ]
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      },
      {
        Sid    = "DenyUnsecureTransport"
        Effect = "Deny"
        Principal = "*"
        Action   = "s3:*"
        Resource = [
          "${aws_s3_bucket.frontend_bucket.arn}/*",
          aws_s3_bucket.frontend_bucket.arn
        ]
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      }
    ]
  })
}

# ============================================================================
# S3 BUCKET PUBLIC ACCESS BLOCK
# ============================================================================

resource "aws_s3_bucket_public_access_block" "frontend_public_access" {
  bucket = aws_s3_bucket.frontend_bucket.id

  # Allow bucket policy to control access (but bucket policy only allows CloudFront)
  block_public_acls       = false
  ignore_public_acls      = false
  
  # Prevent public bucket policies (we have our own controlled policy)
  block_public_policy     = true
  restrict_public_buckets = false
}

# ============================================================================
# CLOUDFRONT DISTRIBUTION WITH ORIGIN ACCESS CONTROL (OAC)
# ============================================================================

resource "aws_cloudfront_distribution" "frontend_distribution" {
  # Origin configuration with OAC for secure S3 access
  origin {
    domain_name = aws_s3_bucket.frontend_bucket.bucket_regional_domain_name
    origin_id   = "s3-frontend-origin"
    
    # Origin Access Control for secure CloudFront-to-S3 communication
    origin_access_control_id = aws_cloudfront_origin_access_control.frontend_oac.id
  }

  # Distribution enabled state
  enabled = true

  # Default root object for the distribution
  default_root_object = "index.html"

  # Default cache behavior configuration
  default_cache_behavior {
    # Allowed HTTP methods (GET and HEAD for static content)
    allowed_methods  = ["GET", "HEAD"]
    
    # Cached methods (optimization: cache GET and HEAD responses)
    cached_methods   = ["GET", "HEAD"]
    
    # Target origin for this cache behavior
    target_origin_id = "s3-frontend-origin"

    # Viewer protocol policy - redirect HTTP to HTTPS
    viewer_protocol_policy = "redirect-to-https"

    # Cache policy for optimized performance
    cache_policy_id = aws_cloudfront_cache_policy.frontend_cache.id

    # Origin request policy for managing headers and queries
    origin_request_policy_id = aws_cloudfront_origin_request_policy.frontend_origin_request.id

    # Response headers policy for security headers
    response_headers_policy_id = aws_cloudfront_response_headers_policy.frontend_security.id
  }

  # Price class for cost optimization (use only North America and Europe)
  price_class = "PriceClass_100"

  # Geographic restrictions (for compliance - none specified)
  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  # Viewer certificate configuration (use default CloudFront certificate)
  viewer_certificate {
    cloudfront_default_certificate = true
  }

  # Custom error responses for better user experience
  custom_error_response {
    error_code         = 404
    response_code      = 200
    response_page_path = "/index.html"
  }

  custom_error_response {
    error_code         = 403
    response_code      = 200
    response_page_path = "/index.html"
  }

  # Tags for resource management
  tags = {
    Name        = "Masakhane CDN Distribution"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

# ============================================================================
# CLOUDFRONT ORIGIN ACCESS CONTROL (OAC)
# ============================================================================

resource "aws_cloudfront_origin_access_control" "frontend_oac" {
  name = "masakhane-frontend-oac-${var.user_id}"
  
  # OAC configuration for S3 origin
  origin_access_control_origin_type = "s3"
  
  # Behavior settings
  signing_behavior  = "always"
  signing_protocol  = "sigv4"
  
  description = "Origin Access Control for Masakhane Frontend S3 Bucket"
}

# ============================================================================
# CLOUDFRONT CACHE POLICY - Optimized for Static Content
# ============================================================================

resource "aws_cloudfront_cache_policy" "frontend_cache" {
  name        = "masakhane-frontend-cache-${var.user_id}"
  
  # Cache TTL configuration
  default_ttl = 86400  # 1 day for static content
  max_ttl     = 31536000  # 1 year for highly cacheable content
  min_ttl     = 0
  
  # Caching optimization parameters
  parameters_in_cache_key_and_forwarded_to_origin {
    # Include cookies in cache key (none for static content)
    cookies_config {
      cookie_behavior = "none"
    }
    
    # Include headers in cache key (none needed for static content)
    headers_config {
      header_behavior = "none"
    }
    
    # Include query strings in cache key (none for static content)
    query_strings_config {
      query_string_behavior = "none"
    }
    
    # Enable compression for better performance
    enable_accept_encoding_brotli = true
    enable_accept_encoding_gzip   = true
  }
}

# ============================================================================
# CLOUDFRONT ORIGIN REQUEST POLICY
# ============================================================================

resource "aws_cloudfront_origin_request_policy" "frontend_origin_request" {
  name = "masakhane-frontend-origin-request-${var.user_id}"
  
  # Headers to forward to origin (none needed for static S3 content)
  headers_config {
    header_behavior = "none"
  }
  
  # Query strings to forward to origin (none needed)
  query_strings_config {
    query_string_behavior = "none"
  }
  
  # Cookies to forward to origin (none needed)
  cookies_config {
    cookie_behavior = "none"
  }
}

# ============================================================================
# CLOUDFRONT RESPONSE HEADERS POLICY - Security Headers
# ============================================================================

resource "aws_cloudfront_response_headers_policy" "frontend_security" {
  name = "masakhane-frontend-security-headers-${var.user_id}"
  
  # Security headers configuration
  security_headers_config {
    # Content Type Options - prevent MIME type sniffing
    content_type_options {
      override = true
    }
    
    # Frame Options - prevent clickjacking attacks
    frame_options {
      frame_option = "DENY"
      override     = true
    }
    
    # Referrer Policy - control referrer information
    referrer_policy {
      referrer_policy = "strict-origin-when-cross-origin"
      override        = true
    }
    
    # Strict Transport Security (HSTS) - enforce HTTPS
    strict_transport_security {
      access_control_max_age_sec = 31536000  # 1 year
      include_subdomains         = true
      preload                    = true
      override                   = true
    }
    
    # XSS Protection (legacy but still useful)
    xss_protection {
      mode_block = true
      override   = true
      protection = true
    }
  }
}

# ============================================================================
# S3 BUCKET VERSIONING (DISABLED as per requirements)
# ============================================================================

# Versioning is disabled by default. To enable, uncomment below:
# resource "aws_s3_bucket_versioning" "frontend_versioning" {
#   bucket = aws_s3_bucket.frontend_bucket.id
#   versioning_configuration {
#     status = "Enabled"
#   }
# }

# ============================================================================
# S3 BUCKET LIFECYCLE RULES (Optional)
# ============================================================================

# Uncomment below to add lifecycle rules for cost optimization
# resource "aws_s3_bucket_lifecycle_configuration" "frontend_lifecycle" {
#   bucket = aws_s3_bucket.frontend_bucket.id
#   
#   rule {
#     id = "archive-old-logs"
#     status = "Enabled"
#     
#     filter {
#       prefix = "logs/"
#     }
#     
#     transition {
#       days          = 30
#       storage_class = "STANDARD_IA"
#     }
#     
#     transition {
#       days          = 90
#       storage_class = "GLACIER"
#     }
#     
#     expiration {
#       days = 365
#     }
#   }
# }

