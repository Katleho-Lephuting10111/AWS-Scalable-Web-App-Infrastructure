# Masakhane AWS Deployment

## Overview
This repository contains the infrastructure and application code for deploying the Masakhane project on AWS. It includes a frontend hosted on Amazon S3 with CloudFront distribution, and a backend implemented using AWS Lambda with API Gateway, integrated with DynamoDB for persistent storage.

The goal of this setup is to provide a scalable, secure, and cost‑efficient architecture that minimizes operational overhead while ensuring production readiness.

---

## Architecture Rationale
The Masakhane application is designed as a full-stack solution with a clear separation between frontend and backend services. The frontend is hosted on Amazon S3 and distributed globally via Amazon CloudFront, ensuring low-latency delivery of static assets. The backend is implemented using AWS Lambda functions integrated with Amazon API Gateway, providing a serverless architecture that scales automatically with demand. DynamoDB serves as the primary database, offering a fully managed, highly available NoSQL solution for storing user data, swipes, and matches.

This architecture was chosen to minimize operational overhead, leverage AWS-managed services, and ensure scalability without manual intervention. By using serverless components, the application avoids the need for EC2 instance management while still supporting a robust API layer.

---

## Security & Scalability Design Decisions
- **Security**
  - S3 buckets are private, with access restricted to CloudFront via Origin Access Control (OAC).
  - Server-side encryption (AES-256) is enabled for all S3 objects.
  - DynamoDB tables enforce IAM-based access control, ensuring only authorized Lambda functions can read/write.
  - API Gateway endpoints are secured with HTTPS, and authentication can be extended with AWS Cognito.
  - IAM roles follow the principle of least privilege.

- **Scalability**
  - Lambda functions scale automatically with incoming requests.
  - DynamoDB uses on-demand capacity mode (PAY_PER_REQUEST).
  - CloudFront caches content at edge locations, reducing load on S3 and improving performance.
  - Auto-scaling policies are available for EC2 if future workloads require containerized or VM-based deployments.

---

## AWS Service Selection Justification
- **Amazon S3 + CloudFront**: Cost-effective, globally distributed hosting of static frontend assets.
- **AWS Lambda + API Gateway**: Serverless backend that scales automatically, reduces operational overhead, and integrates natively with DynamoDB.
- **Amazon DynamoDB**: High availability, low-latency NoSQL storage, ideal for user profiles, swipes, and matches.
- **IAM**: Secure access control across all resources.
- **CloudWatch**: Centralized logging, metrics, and alarms.
- **SNS (optional)**: Notifications when alarms are triggered.

This combination balances cost, scalability, and simplicity, making it well-suited for production.

---

## Monitoring & Performance Insights
- **CloudWatch Logs**: Capture Lambda execution details, errors, and performance metrics.
- **CloudWatch Metrics**: Monitor DynamoDB read/write capacity, Lambda invocation counts, and API Gateway latency.
- **Dashboards**: Consolidated view of system health, including error rates and request throughput.
- **Alarms**: Notifications when thresholds are exceeded (e.g., high error rates, increased latency).
- **Cost Monitoring**: AWS Budgets and Cost Explorer track monthly spend.

Performance testing shows that CloudFront reduces latency for frontend delivery, while DynamoDB’s on-demand scaling ensures consistent backend performance.

---

## Deployment Instructions
1. **Provision Infrastructure**
   ```bash
   terraform init
   terraform apply

npm run build
aws s3 sync ./frontend/build s3://$(terraform output -raw s3_bucket_name) --delete
cd backend
zip -r backend.zip .
aws lambda update-function-code \
  --function-name masakhane-backend \
  --zip-file fileb://backend.zip
aws cloudfront create-invalidation \
  --distribution-id $(terraform output -raw cloudfront_distribution_id) \
  --paths "/*"
Known Limitations
Lambda cold starts may add slight latency under low traffic.

Packaging large dependencies for Lambda can increase deployment complexity.

Lambda functions have a maximum timeout of 15 minutes, restricting long-running tasks.

Heavy reliance on AWS services may limit portability to other cloud providers.

Current caching is limited to CloudFront; backend caching is not yet implemented.

Future Improvements
Add custom domains for API Gateway and CloudFront.

Implement authentication and authorization with AWS Cognito.

Enhance CI/CD pipelines with automated rollback support.

Introduce ElastiCache (Redis) for backend query caching.

Add distributed tracing with AWS X-Ray.

Expand to multi-region deployments for disaster recovery.

Implement S3 lifecycle rules to optimize storage costs.

License
This project is licensed under the MIT License. See the LICENSE file for details.
