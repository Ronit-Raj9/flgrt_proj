#!/bin/bash

# GCP Setup Script for Flagright Application
# This script sets up the GCP project and enables required APIs

set -e

echo "🚀 Setting up GCP for Flagright Application..."
echo ""

# Check if gcloud is installed
if ! command -v gcloud &> /dev/null; then
    echo "❌ gcloud CLI is not installed. Please install it first:"
    echo "   https://cloud.google.com/sdk/docs/install"
    exit 1
fi

# Prompt for project ID
read -p "Enter your GCP Project ID: " PROJECT_ID
if [ -z "$PROJECT_ID" ]; then
    echo "❌ Project ID cannot be empty"
    exit 1
fi

# Prompt for region
read -p "Enter GCP region (default: us-central1): " REGION
REGION=${REGION:-us-central1}

echo ""
echo "📋 Configuration:"
echo "   Project ID: $PROJECT_ID"
echo "   Region: $REGION"
echo ""

# Set the project
echo "🔧 Setting GCP project..."
gcloud config set project $PROJECT_ID

# Enable required APIs
echo "🔌 Enabling required GCP APIs..."
gcloud services enable \
    run.googleapis.com \
    containerregistry.googleapis.com \
    cloudbuild.googleapis.com \
    secretmanager.googleapis.com \
    compute.googleapis.com \
    sqladmin.googleapis.com

echo ""
echo "✅ GCP APIs enabled successfully!"
echo ""

# Create secrets
echo "🔐 Creating secrets in Secret Manager..."
echo ""

# Neo4j URI
read -p "Enter Neo4j URI (e.g., neo4j+s://xxx.databases.neo4j.io): " NEO4J_URI
if [ -z "$NEO4J_URI" ]; then
    echo "⚠️  Neo4j URI is empty. You'll need to set this later."
else
    echo -n "$NEO4J_URI" | gcloud secrets create neo4j-uri --data-file=- --replication-policy=automatic || \
    echo -n "$NEO4J_URI" | gcloud secrets versions add neo4j-uri --data-file=-
fi

# Neo4j User
read -p "Enter Neo4j username (default: neo4j): " NEO4J_USER
NEO4J_USER=${NEO4J_USER:-neo4j}
echo -n "$NEO4J_USER" | gcloud secrets create neo4j-user --data-file=- --replication-policy=automatic || \
echo -n "$NEO4J_USER" | gcloud secrets versions add neo4j-user --data-file=-

# Neo4j Password
read -sp "Enter Neo4j password: " NEO4J_PASSWORD
echo ""
if [ -z "$NEO4J_PASSWORD" ]; then
    echo "⚠️  Neo4j password is empty. You'll need to set this later."
else
    echo -n "$NEO4J_PASSWORD" | gcloud secrets create neo4j-password --data-file=- --replication-policy=automatic || \
    echo -n "$NEO4J_PASSWORD" | gcloud secrets versions add neo4j-password --data-file=-
fi

# Flagright API Key
read -sp "Enter Flagright API Key (optional, press Enter to skip): " FLAGRIGHT_API_KEY
echo ""
if [ -z "$FLAGRIGHT_API_KEY" ]; then
    echo "⚠️  Flagright API Key is empty. Creating empty secret..."
    echo -n "" | gcloud secrets create flagright-api-key --data-file=- --replication-policy=automatic || \
    echo -n "" | gcloud secrets versions add flagright-api-key --data-file=-
else
    echo -n "$FLAGRIGHT_API_KEY" | gcloud secrets create flagright-api-key --data-file=- --replication-policy=automatic || \
    echo -n "$FLAGRIGHT_API_KEY" | gcloud secrets versions add flagright-api-key --data-file=-
fi

echo ""
echo "✅ Secrets created successfully!"
echo ""

# Grant Cloud Run access to secrets
echo "🔑 Granting Cloud Run access to secrets..."
PROJECT_NUMBER=$(gcloud projects describe $PROJECT_ID --format="value(projectNumber)")
SERVICE_ACCOUNT="${PROJECT_NUMBER}-compute@developer.gserviceaccount.com"

gcloud secrets add-iam-policy-binding neo4j-uri \
    --member="serviceAccount:${SERVICE_ACCOUNT}" \
    --role="roles/secretmanager.secretAccessor" || true

gcloud secrets add-iam-policy-binding neo4j-user \
    --member="serviceAccount:${SERVICE_ACCOUNT}" \
    --role="roles/secretmanager.secretAccessor" || true

gcloud secrets add-iam-policy-binding neo4j-password \
    --member="serviceAccount:${SERVICE_ACCOUNT}" \
    --role="roles/secretmanager.secretAccessor" || true

gcloud secrets add-iam-policy-binding flagright-api-key \
    --member="serviceAccount:${SERVICE_ACCOUNT}" \
    --role="roles/secretmanager.secretAccessor" || true

echo ""
echo "✅ GCP setup completed successfully!"
echo ""
echo "📝 Next steps:"
echo "   1. Set up Neo4j Aura database (https://neo4j.com/cloud/aura/)"
echo "   2. Update secrets if needed: gcloud secrets versions add SECRET_NAME --data-file=-"
echo "   3. Run ./deploy-gcp.sh to deploy the application"
echo ""
echo "💡 Save these values:"
echo "   Project ID: $PROJECT_ID"
echo "   Region: $REGION"
echo ""
