# Integration TODO - Frontend ↔ Backend

## STATUS: ✅ ALL INTEGRATION COMPLETE

---

## Step 1: Consolidate Infrastructure ✅ COMPLETED
- [x] Remove duplicate Lambda/API Gateway from `main.tf` (kept in `lambda.tf`)
- [x] DynamoDB tables remain in `main.tf`, Lambda/API Gateway in `lambda.tf`

## Step 2: Add API Gateway URL Output ✅ COMPLETED
- [x] API Gateway endpoint exposed in `outputs.tf`
- [x] `api_gateway_invoke_url` available for frontend configuration

## Step 3: Update Frontend to Use Real API ✅ COMPLETED
- [x] Add API base URL configuration to `script.js`
- [x] Replace hardcoded farmerProfiles with `/api/users` fetch
- [x] Replace hardcoded investorProfiles with `/api/users` fetch
- [x] Implement `/api/swipe` POST for swipe actions (with direction→action mapping)
- [x] Implement `/api/users/{id}/matches` GET for matches display
- [x] Add loading states and error handling
- [x] Add mock data fallback when API unavailable
- [x] Fix API parameter mismatch (swiperId→userId, direction→action)

## Step 4: Verify Backend Handler ✅ COMPLETED
- [x] Handler.js supports all required endpoints
- [x] API endpoints match frontend expectations

---

## Integration Architecture:
```
[Frontend (S3 + CloudFront)] 
        ↓ HTTP API calls
[API Gateway v2] 
        ↓
[Lambda (Express.js)] 
        ↓
[DynamoDB Tables]
```

## API Endpoints:
- GET  /api/health - Health check
- GET  /api/users - Get all users (returns { farmers: [...], investors: [...] })
- GET  /api/users/{id} - Get user by ID
- POST /api/users - Create user
- GET  /api/users/{id}/potential-matches - Get matches
- GET  /api/users/{id}/matches - Get user's matches
- POST /api/swipe - Record a swipe (left/right → like/dislike)

## To Deploy:
1. Run `terraform init && terraform apply` to create infrastructure
2. Upload frontend files to S3 bucket
3. Invalidate CloudFront cache
4. Frontend will call API Gateway endpoint automatically

