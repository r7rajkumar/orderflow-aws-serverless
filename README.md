# OrderFlow — AWS Serverless Order Processing Demo

A full-stack **event-driven** order pipeline built on AWS serverless services.

**Stack:** API Gateway · Lambda (×6) · SQS · SNS · DynamoDB · S3 · React

```
Client → API Gateway → ingest_order → DynamoDB + SQS
                              ↓
                      process_order (business rules)
                              ↓
                         SNS fan-out
                    ┌─────────┼─────────┐
              save_dynamo  save_s3   notify

High-value orders (> $10k) → PENDING_REVIEW → Approvals UI / API
```

---

## Features

- Submit orders via React UI or REST API
- Async processing with SQS and dead-letter queue
- Event fan-out via SNS (archive, persist, notify)
- **Approval workflow** for high-value orders (`GET/POST /approvals`)
- Infrastructure as code with Terraform

---

## Prerequisites

- [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/cli-chap-configure.html) configured (`aws configure`)
- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.5
- [Node.js](https://nodejs.org/) >= 18
- Python 3.12 (Lambda runtime)

---

## Quick deploy

```bash
cd orderflow
export NOTIFICATION_EMAIL=you@example.com
./deploy.sh
```

Or step by step:

### 1. Infrastructure

```bash
cd terraform
terraform init
terraform apply -var="notification_email=you@example.com"
```

Note the outputs: `api_gateway_url`, `s3_frontend_bucket`, `frontend_url`.

### 2. Frontend

```bash
cd ../frontend
cp .env.example .env
# Edit .env — set REACT_APP_API_URL from terraform output api_gateway_url

npm install
npm run build
aws s3 sync build/ s3://YOUR_FRONTEND_BUCKET --delete
```

Open `frontend_url` from Terraform outputs in your browser.

---

## API reference

Set `API` to your `api_gateway_url` output (e.g. `https://YOUR_API_ID.execute-api.YOUR_REGION.amazonaws.com/dev`).

```bash
API=https://YOUR_API_ID.execute-api.YOUR_REGION.amazonaws.com/dev

# Submit an order
curl -X POST $API/orders \
  -H "Content-Type: application/json" \
  -d '{
    "customer_name": "Jane Doe",
    "customer_email": "customer@example.com",
    "items": [
      {"name": "Widget Pro", "qty": 2, "price": 49.99}
    ]
  }'

# List orders
curl $API/orders

# List orders awaiting approval
curl $API/approvals

# Approve a high-value order
curl -X POST $API/approvals \
  -H "Content-Type: application/json" \
  -d '{
    "order_id": "YOUR_ORDER_ID",
    "created_at": "2025-06-09T12:00:00+00:00",
    "action": "approve",
    "note": "Verified with customer"
  }'
```

---

## Approval workflow

Orders over **$10,000** are set to `PENDING_REVIEW`.

| Action | Result |
|--------|--------|
| Approve | Status → `CONFIRMED`, SNS notifies customer |
| Reject  | Status → `FAILED`, SNS notifies customer |

Use the **Approvals** tab in the frontend, or the `/approvals` API.

---

## Test scenarios

| Scenario | How to trigger |
|----------|----------------|
| Normal order → `CONFIRMED` | Total < $10,000 |
| High-value → `PENDING_REVIEW` | Total > $10,000 |
| Over-quantity → `FAILED` | Any item qty > 100 |
| DLQ | Break `process_order`, submit an order |

---

## Project structure

```
orderflow/
├── deploy.sh
├── terraform/
│   ├── main.tf
│   ├── apigateway.tf
│   ├── approvals.tf
│   ├── lambdas.tf
│   ├── queues.tf
│   ├── sns.tf
│   ├── dynamodb.tf
│   ├── s3.tf
│   └── outputs.tf
├── lambdas/
│   ├── ingest_order/
│   ├── process_order/
│   ├── review_order/
│   ├── save_dynamo/
│   ├── save_s3/
│   └── notify/
└── frontend/
    └── src/
        ├── api/orders.js
        ├── components/
        └── App.jsx
```

---

## Push to GitHub

This repo is configured to **exclude secrets and environment-specific data**. Do not commit:

| File | Why |
|------|-----|
| `frontend/.env` | Contains your API URL |
| `terraform/*.tfstate` | Contains AWS account IDs, ARNs, resource URLs |
| `terraform.tfvars` | May contain your email |
| `frontend/build/` | Built with your API URL baked in |
| `node_modules/` | Dependencies |

```bash
cd orderflow

# Initialise (if needed)
git init

git add .
git status   # verify no .env, tfstate, or build/ files are staged

git commit -m "Add OrderFlow AWS serverless order processing demo"

# Create an empty repo on GitHub, then:
git remote add origin https://github.com/YOUR_USERNAME/orderflow.git
git branch -M main
git push -u origin main
```

---

## Tear down

```bash
cd terraform
terraform destroy -var="notification_email=you@example.com"
```

Or: `NOTIFICATION_EMAIL=you@example.com ./deploy.sh destroy`

---

## License

MIT — use freely for learning and portfolio projects.
