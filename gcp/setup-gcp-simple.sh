#!/bin/bash

# Simple GCP Setup Script - Creates empty secrets for deployment
# You can update them later with actual values

set -e

echo "🚀 Setting up GCP secrets..."
echo ""

PROJECT_ID=$(gcloud config get-value project)
if [ -z "$PROJECT_ID" ]; then
    echo "❌ No GCP project set."
    exit 1
fi

echo "📋 Project: $PROJECT_ID"
echo ""

# Create empty secrets (can be updated later)
echo "🔐 Creating secrets..."

# Neo4j URI
echo -n "bolt://localhost:7687" | gcloud secrets create neo4j-uri --data-file=- --replication-policy=automatic 2>/dev/null || \
echo -n "bolt://localhost:7687" | gcloud secrets versions add neo4j-uri --data-file=-

# Neo4j User
echo -n "neo4j" | gcloud secrets create neo4j-user --data-file=- --replication-policy=automatic 2>/dev/null || \
echo -n "neo4j" | gcloud secrets versions add neo4j-user --data-file=-

# Neo4j Password
echo -n "password123" | gcloud secrets create neo4j-password --data-file=- --replication-policy=automatic 2>/dev/null || \
echo -n "password123" | gcloud secrets versions add neo4j-password --data-file=-

# Flagright API Key (empty)
echo -n "" | gcloud secrets create flagright-api-key --data-file=- --replication-policy=automatic 2>/dev/null || \
echo -n "" | gcloud secrets versions add flagright-api-key --data-file=-

echo ""
echo "✅ Secrets created!"
echo ""

# Grant Cloud Run access to secrets
echo "🔑 Granting Cloud Run access to secrets..."
PROJECT_NUMBER=$(gcloud projects describe $PROJECT_ID --format="value(projectNumber)")
SERVICE_ACCOUNT="${PROJECT_NUMBER}-compute@developer.gserviceaccount.com"

for secret in neo4j-uri neo4j-user neo4j-password flagright-api-key; do
    gcloud secrets add-iam-policy-binding $secret \
        --member="serviceAccount:${SERVICE_ACCOUNT}" \
        --role="roles/secretmanager.secretAccessor" 2>/dev/null || true
done

echo ""
echo "✅ Setup complete!"
echo ""
echo "⚠️  Note: Secrets are set to default values."
echo "   Update them before deploying to production:"
echo ""
echo "   echo -n 'YOUR_NEO4J_URI' | gcloud secrets versions add neo4j-uri --data-file=-"
echo "   echo -n 'YOUR_PASSWORD' | gcloud secrets versions add neo4j-password --data-file=-"
echo ""
