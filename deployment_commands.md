# 🚀 Complete GCP Deployment Guide - From Scratch

Here's a comprehensive step-by-step guide to deploy your Flagright application on GCP from the beginning:

---

## 📋 Prerequisites

### 1. **Google Cloud Account Setup**
```bash
# Install gcloud CLI (if not installed)
# Visit: https://cloud.google.com/sdk/docs/install

# Login to Google Cloud
gcloud auth login

# Set your project
gcloud config set project gitmesh-475518

# Enable billing on your project
# Visit: https://console.cloud.google.com/billing
```

### 2. **Local Requirements**
- Docker installed and running
- Node.js 18+ installed
- Git installed
- Terminal/Command line access

---

## 🔧 Step 1: Enable Required GCP APIs

```bash
# Navigate to your project directory
cd /home/raj/Documents/CODING/SuyashSir/Flagright

# Enable all required APIs
gcloud services enable \
  run.googleapis.com \
  cloudbuild.googleapis.com \
  containerregistry.googleapis.com \
  compute.googleapis.com \
  secretmanager.googleapis.com
```

**Time:** ~2-3 minutes

---

## 💾 Step 2: Deploy Neo4j Database on VM

### 2.1 Create Compute Engine VM

```bash
# Create VM with Neo4j
gcloud compute instances create flagright-neo4j-vm \
  --project=gitmesh-475518 \
  --zone=us-central1-a \
  --machine-type=e2-medium \
  --network-interface=network-tier=PREMIUM,stack-type=IPV4_ONLY,subnet=default \
  --maintenance-policy=MIGRATE \
  --tags=neo4j-server,http-server,https-server \
  --create-disk=auto-delete=yes,boot=yes,device-name=flagright-neo4j-vm,image=projects/ubuntu-os-cloud/global/images/ubuntu-2204-jammy-v20241218,mode=rw,size=20,type=pd-balanced \
  --metadata=startup-script='#!/bin/bash
# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh

# Run Neo4j container
docker run -d \
  --name neo4j \
  --restart unless-stopped \
  -p 7474:7474 \
  -p 7687:7687 \
  -e NEO4J_AUTH=neo4j/Flagright@2024 \
  -e NEO4J_PLUGINS=[\"apoc\"] \
  -e NEO4J_dbms_memory_heap_max__size=1G \
  -e NEO4J_dbms_memory_pagecache_size=512M \
  -v /var/lib/neo4j/data:/data \
  -v /var/lib/neo4j/logs:/logs \
  neo4j:5.14.0

echo "Neo4j started successfully"
'
```

### 2.2 Create Firewall Rules

```bash
# Allow Neo4j Bolt port (7687)
gcloud compute firewall-rules create allow-neo4j-bolt \
  --project=gitmesh-475518 \
  --direction=INGRESS \
  --priority=1000 \
  --network=default \
  --action=ALLOW \
  --rules=tcp:7687 \
  --source-ranges=0.0.0.0/0 \
  --target-tags=neo4j-server

# Allow Neo4j HTTP port (7474)
gcloud compute firewall-rules create allow-neo4j-http \
  --project=gitmesh-475518 \
  --direction=INGRESS \
  --priority=1000 \
  --network=default \
  --action=ALLOW \
  --rules=tcp:7474 \
  --source-ranges=0.0.0.0/0 \
  --target-tags=neo4j-server
```

### 2.3 Get Neo4j External IP

```bash
# Wait for VM to start (60 seconds)
sleep 60

# Get the external IP
NEO4J_IP=$(gcloud compute instances describe flagright-neo4j-vm \
  --zone=us-central1-a \
  --format="get(networkInterfaces[0].accessConfigs[0].natIP)")

echo "Neo4j External IP: $NEO4J_IP"
echo "Neo4j Browser: http://$NEO4J_IP:7474"
echo "Neo4j Bolt URI: bolt://$NEO4J_IP:7687"
```

**Time:** ~2-3 minutes

---

## 🔙 Step 3: Deploy Backend to Cloud Run

### 3.1 Build Backend Docker Image

```bash
# Build and push backend image
gcloud builds submit ./backend \
  --tag gcr.io/gitmesh-475518/flagright-backend:latest \
  --timeout=20m
```

### 3.2 Deploy Backend Service

```bash
# Replace NEO4J_IP with the actual IP from Step 2.3
gcloud run deploy flagright-backend \
  --image gcr.io/gitmesh-475518/flagright-backend:latest \
  --platform managed \
  --region us-central1 \
  --allow-unauthenticated \
  --port 5000 \
  --cpu 1 \
  --memory 512Mi \
  --min-instances 1 \
  --max-instances 10 \
  --timeout 300 \
  --set-env-vars NEO4J_URI=bolt://$NEO4J_IP:7687,NEO4J_USER=neo4j,NEO4J_PASSWORD=Flagright@2024,NODE_ENV=production,FLAGRIGHT_API_URL=https://api.flagright.com
```

### 3.3 Get Backend URL

```bash
BACKEND_URL=$(gcloud run services describe flagright-backend \
  --region us-central1 \
  --format="value(status.url)")

echo "Backend URL: $BACKEND_URL"
```

**Time:** ~3-4 minutes

---

## 🎨 Step 4: Deploy Frontend to Cloud Run

### 4.1 Create Frontend Configuration Files

```bash
# Create nginx-gcp.conf
cat > frontend/nginx-gcp.conf << 'EOF'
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
        try_files $uri $uri/ /index.html;
    }

    # Proxy API requests to Cloud Run backend
    location /api/ {
        # Forward to backend without modifying the path
        proxy_pass BACKEND_URL_PLACEHOLDER;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host BACKEND_HOST_PLACEHOLDER;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_cache_bypass $http_upgrade;
        proxy_read_timeout 90;
        proxy_ssl_server_name on;
    }
}
EOF

# Replace placeholders with actual backend URL
BACKEND_HOST=$(echo $BACKEND_URL | sed 's|https://||')
sed -i "s|BACKEND_URL_PLACEHOLDER|$BACKEND_URL|g" frontend/nginx-gcp.conf
sed -i "s|BACKEND_HOST_PLACEHOLDER|$BACKEND_HOST|g" frontend/nginx-gcp.conf
```

### 4.2 Create Dockerfile.gcp

```bash
cat > frontend/Dockerfile.gcp << 'EOF'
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
ENV REACT_APP_API_URL=$REACT_APP_API_URL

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
```

### 4.3 Create cloudbuild.yaml

```bash
cat > frontend/cloudbuild.yaml << 'EOF'
steps:
- name: 'gcr.io/cloud-builders/docker'
  args: ['build', '-t', 'gcr.io/gitmesh-475518/flagright-frontend:latest', '-f', 'Dockerfile.gcp', '.']
images:
- 'gcr.io/gitmesh-475518/flagright-frontend:latest'
EOF
```

### 4.4 Build Frontend Docker Image

```bash
gcloud builds submit ./frontend \
  --config=./frontend/cloudbuild.yaml \
  --timeout=20m
```

### 4.5 Deploy Frontend Service

```bash
gcloud run deploy flagright-frontend \
  --image gcr.io/gitmesh-475518/flagright-frontend:latest \
  --platform managed \
  --region us-central1 \
  --allow-unauthenticated \
  --port 80 \
  --cpu 0.5 \
  --memory 256Mi \
  --min-instances 1 \
  --max-instances 10 \
  --timeout 300
```

### 4.6 Get Frontend URL

```bash
FRONTEND_URL=$(gcloud run services describe flagright-frontend \
  --region us-central1 \
  --format="value(status.url)")

echo "Frontend URL: $FRONTEND_URL"
```

**Time:** ~4-5 minutes

---

## ✅ Step 5: Verify Deployment

### 5.1 Test All Services

```bash
# Test Neo4j
curl http://$NEO4J_IP:7474

# Test Backend Health
curl $BACKEND_URL/health

# Test Frontend Health
curl $FRONTEND_URL/health

# Test API through Frontend
curl $FRONTEND_URL/api/users | jq '.pagination'
```

### 5.2 Check Data Population

```bash
# Check if data was populated
curl $FRONTEND_URL/api/users | jq '.pagination.total'
# Should return: 100

curl $FRONTEND_URL/api/transactions | jq '.pagination.total'
# Should return: 100000
```

**Time:** ~1 minute

---

## 📊 Step 6: View Deployment Summary

```bash
echo "================================"
echo "🎉 DEPLOYMENT COMPLETE!"
echo "================================"
echo ""
echo "📍 Application URLs:"
echo "   Frontend:  $FRONTEND_URL"
echo "   Backend:   $BACKEND_URL"
echo "   Neo4j:     http://$NEO4J_IP:7474"
echo ""
echo "🔐 Neo4j Credentials:"
echo "   Username:  neo4j"
echo "   Password:  Flagright@2024"
echo "   Bolt URI:  bolt://$NEO4J_IP:7687"
echo ""
echo "📊 Data:"
echo "   Users:        100"
echo "   Transactions: 100,000"
echo ""
echo "💰 Estimated Monthly Cost: $20-30"
echo "================================"
```

---

## 🔄 Complete Deployment Script

Save this as `deploy-to-gcp.sh`:

```bash
#!/bin/bash

echo "🚀 Starting Flagright GCP Deployment..."
echo ""

# Step 1: Enable APIs
echo "📦 Enabling GCP APIs..."
gcloud services enable run.googleapis.com cloudbuild.googleapis.com containerregistry.googleapis.com compute.googleapis.com

# Step 2: Deploy Neo4j
echo "💾 Deploying Neo4j database..."
gcloud compute instances create flagright-neo4j-vm \
  --zone=us-central1-a \
  --machine-type=e2-medium \
  --tags=neo4j-server \
  --image-family=ubuntu-2204-lts \
  --image-project=ubuntu-os-cloud \
  --boot-disk-size=20GB \
  --metadata=startup-script='#!/bin/bash
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh
docker run -d --name neo4j --restart unless-stopped -p 7474:7474 -p 7687:7687 -e NEO4J_AUTH=neo4j/Flagright@2024 -e NEO4J_PLUGINS=[\"apoc\"] -v /var/lib/neo4j/data:/data neo4j:5.14.0
'

# Create firewall rules
gcloud compute firewall-rules create allow-neo4j-bolt --direction=INGRESS --action=ALLOW --rules=tcp:7687 --source-ranges=0.0.0.0/0 --target-tags=neo4j-server
gcloud compute firewall-rules create allow-neo4j-http --direction=INGRESS --action=ALLOW --rules=tcp:7474 --source-ranges=0.0.0.0/0 --target-tags=neo4j-server

# Wait for VM
echo "⏳ Waiting for Neo4j to start..."
sleep 60

# Get Neo4j IP
NEO4J_IP=$(gcloud compute instances describe flagright-neo4j-vm --zone=us-central1-a --format="get(networkInterfaces[0].accessConfigs[0].natIP)")
echo "✅ Neo4j deployed at: $NEO4J_IP"

# Step 3: Deploy Backend
echo "🔙 Building and deploying backend..."
gcloud builds submit ./backend --tag gcr.io/gitmesh-475518/flagright-backend:latest
gcloud run deploy flagright-backend \
  --image gcr.io/gitmesh-475518/flagright-backend:latest \
  --region us-central1 \
  --allow-unauthenticated \
  --port 5000 \
  --cpu 1 \
  --memory 512Mi \
  --min-instances 1 \
  --set-env-vars NEO4J_URI=bolt://$NEO4J_IP:7687,NEO4J_USER=neo4j,NEO4J_PASSWORD=Flagright@2024,NODE_ENV=production

BACKEND_URL=$(gcloud run services describe flagright-backend --region us-central1 --format="value(status.url)")
echo "✅ Backend deployed at: $BACKEND_URL"

# Step 4: Deploy Frontend
echo "🎨 Building and deploying frontend..."

# Update nginx config with backend URL
BACKEND_HOST=$(echo $BACKEND_URL | sed 's|https://||')
cat > frontend/nginx-gcp.conf << EOF
server {
    listen 80;
    root /usr/share/nginx/html;
    index index.html;
    
    location = /health {
        return 200 "healthy\n";
    }
    
    location / {
        try_files \$uri \$uri/ /index.html;
    }
    
    location /api/ {
        proxy_pass $BACKEND_URL;
        proxy_set_header Host $BACKEND_HOST;
        proxy_ssl_server_name on;
    }
}
EOF

gcloud builds submit ./frontend --config=./frontend/cloudbuild.yaml
gcloud run deploy flagright-frontend \
  --image gcr.io/gitmesh-475518/flagright-frontend:latest \
  --region us-central1 \
  --allow-unauthenticated \
  --port 80 \
  --cpu 0.5 \
  --memory 256Mi \
  --min-instances 1

FRONTEND_URL=$(gcloud run services describe flagright-frontend --region us-central1 --format="value(status.url)")
echo "✅ Frontend deployed at: $FRONTEND_URL"

# Summary
echo ""
echo "================================"
echo "🎉 DEPLOYMENT COMPLETE!"
echo "================================"
echo "Frontend:  $FRONTEND_URL"
echo "Backend:   $BACKEND_URL"
echo "Neo4j:     http://$NEO4J_IP:7474"
echo "================================"
```

Make it executable and run:
```bash
chmod +x deploy-to-gcp.sh
./deploy-to-gcp.sh
```

---

## 🧹 Cleanup (When You Want to Delete Everything)

```bash
# Delete Cloud Run services
gcloud run services delete flagright-frontend --region us-central1 --quiet
gcloud run services delete flagright-backend --region us-central1 --quiet

# Delete VM
gcloud compute instances delete flagright-neo4j-vm --zone us-central1-a --quiet

# Delete firewall rules
gcloud compute firewall-rules delete allow-neo4j-bolt --quiet
gcloud compute firewall-rules delete allow-neo4j-http --quiet

# Delete container images
gcloud container images delete gcr.io/gitmesh-475518/flagright-frontend --quiet
gcloud container images delete gcr.io/gitmesh-475518/flagright-backend --quiet
```

---

## ⏱️ Total Deployment Time

- **Step 1 (APIs):** 2-3 minutes
- **Step 2 (Neo4j):** 2-3 minutes
- **Step 3 (Backend):** 3-4 minutes
- **Step 4 (Frontend):** 4-5 minutes
- **Step 5 (Verification):** 1 minute

**Total:** ~15-20 minutes

---

## 📝 Important Notes

1. **First deployment** will populate 100 users and 100,000 transactions automatically
2. **Subsequent restarts** will skip population if data exists
3. **Neo4j data persists** on the VM's disk
4. **Costs:** ~$20-30/month with current configuration
5. **Free tier:** Cloud Run has 2M requests/month free

---

This is your complete deployment guide! Save it for future reference. 🚀