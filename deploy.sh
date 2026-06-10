#!/usr/bin/env bash
# deploy.sh — one-command deploy for OrderFlow
# Usage:
#   NOTIFICATION_EMAIL=you@example.com ./deploy.sh
#   ./deploy.sh destroy
set -e

NOTIFICATION_EMAIL="${NOTIFICATION_EMAIL:?Set NOTIFICATION_EMAIL (e.g. export NOTIFICATION_EMAIL=you@example.com)}"

if [ "$1" = "destroy" ]; then
  echo "⚠️  Destroying all OrderFlow resources..."
  cd terraform && terraform destroy -auto-approve -var="notification_email=$NOTIFICATION_EMAIL"
  exit 0
fi

echo "🚀 Deploying OrderFlow to AWS..."

# 1. Deploy infrastructure
cd terraform
terraform init
terraform apply -auto-approve -var="notification_email=$NOTIFICATION_EMAIL"

# 2. Capture API endpoint
API_URL=$(terraform output -raw api_gateway_url)
FRONTEND_BUCKET=$(terraform output -raw s3_frontend_bucket)
echo ""
echo "✅ Infrastructure deployed"
echo "   API endpoint: $API_URL"

# 3. Write frontend env (local only — .env is gitignored)
cd ../frontend
echo "REACT_APP_API_URL=$API_URL" > .env
echo "   Frontend .env written"

# 4. Install, build, and deploy frontend to S3
npm install
npm run build
aws s3 sync build/ "s3://$FRONTEND_BUCKET" --delete

FRONTEND_URL=$(cd ../terraform && terraform output -raw frontend_url)
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Done!"
echo ""
echo "  Backend:   $API_URL/orders"
echo "  Approvals: $API_URL/approvals"
echo "  Frontend:  $FRONTEND_URL"
echo ""
echo "  Quick test:"
echo "  curl -X POST $API_URL/orders \\"
echo "    -H 'Content-Type: application/json' \\"
echo "    -d '{\"customer_email\":\"customer@example.com\",\"customer_name\":\"Jane\",\"items\":[{\"name\":\"Widget\",\"qty\":2,\"price\":49.99}]}'"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
