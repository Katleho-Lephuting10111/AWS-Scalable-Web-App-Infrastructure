# ============================================================================
# IAM POLICIES FOR S3 BUCKET DEPLOYMENT
# ============================================================================
# Purpose: Grant CI/CD pipelines and developers appropriate permissions
# Principle: Least privilege access - only what's needed for deployment
# Security: Deny all other public access attempts
# ============================================================================

# ============================================================================
# IAM POLICY FOR CI/CD DEPLOYMENT USER/ROLE
# ============================================================================

resource "aws_iam_policy" "s3_deployment_policy" {
  name        = "MasakhaneS3DeploymentPolicy-${var.environment}"
  description = "Policy for CI/CD deployment to S3 frontend bucket with least privilege access"

  # Define the policy document
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # ALLOW: Upload files to S3 bucket
      {
        Sid    = "AllowPutObject"
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:PutObjectAcl"
        ]
        Resource = "${aws_s3_bucket.frontend_bucket.arn}/*"
      },
      
      # ALLOW: Delete files from S3 bucket (for deployments)
      {
        Sid    = "AllowDeleteObject"
        Effect = "Allow"
        Action = [
          "s3:DeleteObject"
        ]
        Resource = "${aws_s3_bucket.frontend_bucket.arn}/*"
      },
      
      # ALLOW: List bucket contents (for deployment tools to check existing files)
      {
        Sid    = "AllowListBucket"
        Effect = "Allow"
        Action = [
          "s3:ListBucket"
        ]
        Resource = aws_s3_bucket.frontend_bucket.arn
      },
      
      # ALLOW: Get bucket location (needed for some AWS SDK operations)
      {
        Sid    = "AllowGetBucketLocation"
        Effect = "Allow"
        Action = [
          "s3:GetBucketLocation"
        ]
        Resource = aws_s3_bucket.frontend_bucket.arn
      },
      
      # DENY: Any other S3 actions (security - least privilege)
      {
        Sid    = "DenyOtherActions"
        Effect = "Deny"
        Action = [
          "s3:*"  # This denies all S3 actions not explicitly allowed above
        ]
        NotResource = [
          "${aws_s3_bucket.frontend_bucket.arn}/*",
          aws_s3_bucket.frontend_bucket.arn
        ]
      },
      
      # DENY: Public access attempts (security best practice)
      {
        Sid    = "DenyPublicAccess"
        Effect = "Deny"
        Action = [
          "s3:PutBucketPublicAccessBlock",
          "s3:DeleteBucketPolicy"
        ]
        Resource = aws_s3_bucket.frontend_bucket.arn
        Condition = {
          StringEquals = {
            "aws:PrincipalArn" = var.deployment_user_arn
          }
        }
      },
      
      # ALLOW: Get CloudFront distribution info (for cache invalidation)
      {
        Sid    = "AllowCloudFrontOperations"
        Effect = "Allow"
        Action = [
          "cloudfront:GetDistribution",
          "cloudfront:GetDistributionConfig",
          "cloudfront:CreateInvalidation",
          "cloudfront:ListInvalidations"
        ]
        Resource = aws_cloudfront_distribution.frontend_distribution.arn
      }
    ]
  })

  tags = {
    Name        = "Masakhane S3 Deployment Policy"
    Environment = var.environment
    Project     = var.project_name
    Purpose     = "CI/CD Deployment Permissions"
    ManagedBy   = "Terraform"
  }
}

# ============================================================================
# IAM ROLE FOR CI/CD DEPLOYMENT (Example - can be used with AWS CodePipeline, GitHub Actions, etc.)
# ============================================================================

resource "aws_iam_role" "s3_deployment_role" {
  name = "MasakhaneS3DeploymentRole-${var.environment}"

  # Trust policy allowing specific services to assume this role
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = [
            "codebuild.amazonaws.com",      # AWS CodeBuild
            "codepipeline.amazonaws.com",   # AWS CodePipeline
            "ec2.amazonaws.com"             # EC2 instances (if needed)
          ]
        }
        Action = "sts:AssumeRole"
      },
      # Allow GitHub Actions to assume role (if using AWS OIDC)
      {
        Effect = "Allow"
        Principal = {
          Federated = "arn:aws:iam::${var.aws_account_id}:oidc-provider/token.actions.githubusercontent.com"
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          }
          StringLike = {
            "token.actions.githubusercontent.com:sub" = "repo:${var.github_repo_path}:*"
          }
        }
      },
      # Allow GitLab CI/CD to assume role (if using AWS OIDC)
      {
        Effect = "Allow"
        Principal = {
          Federated = "arn:aws:iam::${var.aws_account_id}:oidc-provider/${var.gitlab_oidc_provider}"
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "${var.gitlab_oidc_provider}:aud" = "sts.amazonaws.com"
          }
        }
      }
    ]
  })

  # Maximum session duration (for long-running deployments)
  max_session_duration = 3600  # 1 hour

  tags = {
    Name        = "Masakhane S3 Deployment Role"
    Environment = var.environment
    Project     = var.project_name
    Purpose     = "CI/CD Deployment Role"
    ManagedBy   = "Terraform"
  }
}

# ============================================================================
# ATTACH DEPLOYMENT POLICY TO DEPLOYMENT ROLE
# ============================================================================

resource "aws_iam_role_policy_attachment" "s3_deployment_policy_attachment" {
  role       = aws_iam_role.s3_deployment_role.name
  policy_arn = aws_iam_policy.s3_deployment_policy.arn
}

# ============================================================================
# IAM POLICY FOR DEVELOPER ACCESS (Limited permissions for local development)
# ============================================================================

resource "aws_iam_policy" "developer_s3_policy" {
  name        = "MasakhaneDeveloperS3Policy-${var.environment}"
  description = "Policy for developers to upload files to S3 bucket during development"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # ALLOW: Upload and list files (for development purposes)
      {
        Sid    = "AllowDeveloperOperations"
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:PutObjectAcl",
          "s3:ListBucket"
        ]
        Resource = [
          "${aws_s3_bucket.frontend_bucket.arn}/*",
          aws_s3_bucket.frontend_bucket.arn
        ]
      },
      
      # DENY: Delete operations (developers should not delete in production)
      {
        Sid    = "DenyDeleteInProduction"
        Effect = "Deny"
        Action = [
          "s3:DeleteObject"
        ]
        Resource = "${aws_s3_bucket.frontend_bucket.arn}/*"
        Condition = {
          StringEquals = {
            "aws:PrincipalAccount" = var.aws_account_id
          }
        }
      },
      
      # DENY: Access to other S3 buckets (least privilege)
      {
        Sid    = "DenyOtherBuckets"
        Effect = "Deny"
        Action = [
          "s3:*"
        ]
        NotResource = [
          "${aws_s3_bucket.frontend_bucket.arn}/*",
          aws_s3_bucket.frontend_bucket.arn
        ]
      }
    ]
  })

  tags = {
    Name        = "Masakhane Developer S3 Policy"
    Environment = var.environment
    Project     = var.project_name
    Purpose     = "Developer Access Permissions"
    ManagedBy   = "Terraform"
  }
}

# ============================================================================
# IAM GROUP FOR DEVELOPERS (Optional - for managing multiple developers)
# ============================================================================

resource "aws_iam_group" "developers" {
  name = "MasakhaneDevelopers-${var.environment}"
}

resource "aws_iam_group_policy_attachment" "developer_policy_attachment" {
  group      = aws_iam_group.developers.name
  policy_arn = aws_iam_policy.developer_s3_policy.arn
}

# ============================================================================
# EC2 INSTANCE PROFILE (for compute.tf)
# ============================================================================

resource "aws_iam_instance_profile" "ec2_instance_profile" {
  name = "ec2-instance-profile"
  role = aws_iam_role.ec2_role.name
}

resource "aws_iam_role" "ec2_role" {
  name = "ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ec2_ssm" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# ============================================================================
# S3 ACCESS POINT (Optional - for more granular access control)
# ============================================================================

# Note: S3 Access Point removed due to Terraform limitation with self-referential policies
# The bucket policy in S3.tf already provides secure access control for CloudFront
# To add an access point later, use a static name or reference the bucket ARN only

# ============================================================================
# CLOUDWATCH METRICS FOR S3 (Optional monitoring)
# ============================================================================

resource "aws_s3_bucket_metric" "frontend_requests" {
  bucket = aws_s3_bucket.frontend_bucket.id
  name   = "FrontendBucketMetrics"
}

# ============================================================================
# NOTES FOR USAGE:
# ============================================================================
# 
# 1. To use the deployment role in GitHub Actions:
#    - Configure OIDC provider in AWS
#    - Add the role ARN to GitHub repository secrets
#    - Use aws-actions/configure-aws-credentials action
#
# 2. To attach policy to existing user:
#    aws iam attach-user-policy --user-name <username> --policy-arn <policy-arn>
#
# 3. To add developers to the group:
#    aws iam add-user-to-group --user-name <username> --group-name <group-name>
#
# 4. For local development, ensure AWS credentials are configured:
#    aws configure set profile.default.region eu-west-1
#
# ============================================================================

