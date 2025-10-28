#!/bin/bash

# GCP Deployment Script for Flagright Application with Neo4j on Cloud Run
# This script deploys Neo4j, Backend, and Frontend to Google Cloud Run

set -e

echo "🚀 Deploying Flagright Application with Neo4j to GCP..."
echo ""
echo "⚠️  WARNING: Neo4j on Cloud Run has limitations:"
echo "   - Data is NOT persistent (use Cloud SQL or persistent disk)"
echo "   - Better for development/testing"
echo "   - For production, use Neo4j Aura or Compute Engine VM"
echo ""

# Check if gcloud is installed
if ! command -v gcloud &> /dev/null; then
    echo "❌ gcloud CLI is not installed. Please install it first:"
    echo "   https://cloud.google.com/sdk/docs/install"
    exit 1
fi

# Get current project
PROJECT_ID=$(gcloud config get-value project)
if [ -z "$PROJECT_ID" ]; then
    echo "❌ No GCP project set. Run: gcloud config set project PROJECT_ID"
    exit 1
fi

# Prompt for region
read -p "Enter GCP region (default: us-central1): " REGION
REGION=${REGION:-us-central1}

# Prompt for Neo4j password
read -sp "Enter Neo4j password (default: password123): " NEO4J_PASSWORD
echo ""
NEO4J_PASSWORD=${NEO4J_PASSWORD:-password123}

echo ""
echo "📋 Deployment Configuration:"
echo "   Project ID: $PROJECT_ID"
echo "   Region: $REGION"
echo "   Neo4j Password: ********"
echo ""

read -p "Continue with deployment? (y/N): " CONFIRM
if [[ ! $CONFIRM =~ ^[Yy]$ ]]; then
    echo "❌ Deployment cancelled"
    exit 1
fi

echo ""
echo "🔨 Building and deploying services..."
echo ""

# Navigate to project root
cd "$(dirname "$0")/.."

# Deploy Neo4j first
echo "📦 Building Neo4j image..."
gcloud builds submit ./neo4j \
    --tag gcr.io/$PROJECT_ID/flagright-neo4j:latest \
    --timeout=20m

echo ""
echo "🚀 Deploying Neo4j to Cloud Run..."
echo "⚠️  Note: Neo4j data will NOT persist across restarts on Cloud Run"
echo ""

gcloud run deploy flagright-neo4j \
    --image gcr.io/$PROJECT_ID/flagright-neo4j:latest \
    --platform managed \
    --region $REGION \
    --no-allow-unauthenticated \
    --port 7687 \
    --cpu 2 \
    --memory 2Gi \
    --min-instances 1 \
    --max-instances 1 \
    --timeout 300 \
    --set-env-vars "NEO4J_AUTH=neo4j/${NEO4J_PASSWORD}"

# Get Neo4j internal URL
NEO4J_URL=$(gcloud run services describe flagright-neo4j --region $REGION --format 'value(status.url)')
NEO4J_HOST=$(echo $NEO4J_URL | sed 's|https://||')
NEO4J_URI="bolt://${NEO4J_HOST}:7687"

echo ""
echo "✅ Neo4j deployed at: $NEO4J_URL"
echo "   Internal URI: $NEO4J_URI"
echo ""

# Build and deploy backend
echo "📦 Building backend image..."
gcloud builds submit ./backend \
    --tag gcr.io/$PROJECT_ID/flagright-backend:latest \
    --timeout=20m

echo ""
echo "🚀 Deploying backend to Cloud Run..."
gcloud run deploy flagright-backend \
    --image gcr.io/$PROJECT_ID/flagright-backend:latest \
    --platform managed \
    --region $REGION \
    --allow-unauthenticated \
    --port 5000 \
    --cpu 1 \
    --memory 512Mi \
    --min-instances 1 \
    --max-instances 10 \
    --timeout 300 \
    --set-env-vars "NODE_ENV=production,NEO4J_URI=${NEO4J_URI},NEO4J_USER=neo4j,NEO4J_PASSWORD=${NEO4J_PASSWORD},FLAGRIGHT_API_URL=https://api.flagright.com"

# Get backend URL
BACKEND_URL=$(gcloud run services describe flagright-backend --region $REGION --format 'value(status.url)')
echo ""
echo "✅ Backend deployed at: $BACKEND_URL"
echo ""

# Update frontend nginx config with backend URL
echo "🔧 Updating frontend configuration..."
BACKEND_HOST=$(echo $BACKEND_URL | sed 's|https://||')

# Create temporary nginx config for GCP
cat > ./frontend/nginx-gcp.conf << EOF
server {
    listen 80;
    server_name localhost;
    root /usr/share/nginx/html;
    index index.html;

    # Disable access log for health checks
    location = /health {
        access_log off;
        return 200 "healthy\n";
        add_header Content-Type text/plain;
    }

    location / {
        try_files \$uri \$uri/ /index.html;
    }

    location /api {
        proxy_pass $BACKEND_URL;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $BACKEND_HOST;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_cache_bypass \$http_upgrade;
        proxy_read_timeout 90;
    }
}
EOF

# Create temporary Dockerfile for GCP frontend
cat > ./frontend/Dockerfile.gcp << EOF
# Build stage
FROM node:18-alpine as build

WORKDIR /app

# Copy package files
COPY package*.json ./

# Install dependencies
RUN npm install

# Copy application code
COPY . .

# Build argument for API URL
ARG REACT_APP_API_URL=/api
ENV REACT_APP_API_URL=\$REACT_APP_API_URL

# Build the application
RUN npm run build

# Production stage
FROM nginx:alpine

# Copy built files
COPY --from=build /app/build /usr/share/nginx/html

# Copy GCP nginx configuration
COPY nginx-gcp.conf /etc/nginx/conf.d/default.conf

# Set proper permissions
RUN chown -R nginx:nginx /usr/share/nginx/html && \
    chown -R nginx:nginx /var/cache/nginx && \
    chown -R nginx:nginx /var/log/nginx && \
    touch /var/run/nginx.pid && \
    chown -R nginx:nginx /var/run/nginx.pid

EXPOSE 80

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://localhost:80/health || exit 1

CMD ["nginx", "-g", "daemon off;"]
EOF

# Build and deploy frontend
echo "📦 Building frontend image..."
gcloud builds submit ./frontend \
    --tag gcr.io/$PROJECT_ID/flagright-frontend:latest \
    --timeout=20m \
    --dockerfile=Dockerfile.gcp

echo ""
echo "🚀 Deploying frontend to Cloud Run..."
gcloud run deploy flagright-frontend \
    --image gcr.io/$PROJECT_ID/flagright-frontend:latest \
    --platform managed \
    --region $REGION \
    --allow-unauthenticated \
    --port 80 \
    --cpu 0.5 \
    --memory 256Mi \
    --min-instances 1 \
    --max-instances 10 \
    --timeout 300

# Get frontend URL
FRONTEND_URL=$(gcloud run services describe flagright-frontend --region $REGION --format 'value(status.url)')

# Clean up temporary files
rm -f ./frontend/nginx-gcp.conf ./frontend/Dockerfile.gcp

echo ""
echo "╔════════════════════════════════════════════════════════════════════════════╗"
echo "║                    ✅ DEPLOYMENT SUCCESSFUL!                                ║"
echo "╚════════════════════════════════════════════════════════════════════════════╝"
echo ""
echo "🌐 Application URLs:"
echo "   Frontend:  $FRONTEND_URL"
echo "   Backend:   $BACKEND_URL"
echo "   Neo4j:     $NEO4J_URL (internal only)"
echo ""
echo "🔐 Neo4j Credentials:"
echo "   URI: $NEO4J_URI"
echo "   Username: neo4j"
echo "   Password: $NEO4J_PASSWORD"
echo ""
echo "⚠️  IMPORTANT - Neo4j Data Persistence:"
echo "   Neo4j on Cloud Run does NOT persist data across restarts!"
echo "   For production, consider:"
echo "   1. Neo4j Aura (managed, recommended)"
echo "   2. Compute Engine VM with persistent disk"
echo "   3. GKE with StatefulSets and persistent volumes"
echo ""
echo "📊 View logs:"
echo "   gcloud run logs read flagright-neo4j --region $REGION --limit 50"
echo "   gcloud run logs read flagright-backend --region $REGION --limit 50"
echo "   gcloud run logs read flagright-frontend --region $REGION --limit 50"
echo ""
echo "🔧 Manage services:"
echo "   gcloud run services list --region $REGION"
echo ""
echo "📝 Next steps:"
echo "   1. Test the application: $FRONTEND_URL"
echo "   2. Populate Neo4j with data"
echo "   3. Consider migrating to persistent Neo4j for production"
echo ""
