#!/bin/bash

# Script to deploy Neo4j on a Compute Engine VM with persistent disk
# This provides a persistent Neo4j instance for your Cloud Run services

set -e

echo "🚀 Setting up Neo4j on Google Compute Engine VM..."
echo ""

# Check if gcloud is installed
if ! command -v gcloud &> /dev/null; then
    echo "❌ gcloud CLI is not installed."
    exit 1
fi

# Get current project
PROJECT_ID=$(gcloud config get-value project)
if [ -z "$PROJECT_ID" ]; then
    echo "❌ No GCP project set."
    exit 1
fi

# Configuration
read -p "Enter VM name (default: neo4j-vm): " VM_NAME
VM_NAME=${VM_NAME:-neo4j-vm}

read -p "Enter zone (default: us-central1-a): " ZONE
ZONE=${ZONE:-us-central1-a}

read -sp "Enter Neo4j password: " NEO4J_PASSWORD
echo ""

echo ""
echo "📋 Configuration:"
echo "   Project: $PROJECT_ID"
echo "   VM Name: $VM_NAME"
echo "   Zone: $ZONE"
echo ""

read -p "Continue? (y/N): " CONFIRM
if [[ ! $CONFIRM =~ ^[Yy]$ ]]; then
    exit 1
fi

echo ""
echo "🔨 Creating Compute Engine VM with Neo4j..."

# Create VM with Docker
gcloud compute instances create $VM_NAME \
    --project=$PROJECT_ID \
    --zone=$ZONE \
    --machine-type=e2-medium \
    --boot-disk-size=20GB \
    --boot-disk-type=pd-standard \
    --image-family=cos-stable \
    --image-project=cos-cloud \
    --tags=neo4j-server \
    --metadata=startup-script="#!/bin/bash
# Install and run Neo4j in Docker
docker run -d \
  --name neo4j \
  --restart always \
  -p 7474:7474 \
  -p 7687:7687 \
  -v /mnt/disks/neo4j-data:/data \
  -e NEO4J_AUTH=neo4j/${NEO4J_PASSWORD} \
  -e NEO4J_PLUGINS='[\"apoc\"]' \
  -e NEO4J_dbms_memory_heap_max__size=1G \
  -e NEO4J_dbms_memory_pagecache_size=512M \
  neo4j:5.14.0
"

echo ""
echo "🔥 Creating firewall rules..."

# Create firewall rule for Neo4j
gcloud compute firewall-rules create allow-neo4j \
    --project=$PROJECT_ID \
    --allow=tcp:7474,tcp:7687 \
    --source-ranges=0.0.0.0/0 \
    --target-tags=neo4j-server \
    --description="Allow Neo4j access" || echo "Firewall rule may already exist"

# Get VM external IP
sleep 10
EXTERNAL_IP=$(gcloud compute instances describe $VM_NAME --zone=$ZONE --format='get(networkInterfaces[0].accessConfigs[0].natIP)')

echo ""
echo "✅ Neo4j VM created successfully!"
echo ""
echo "📋 Connection Details:"
echo "   External IP: $EXTERNAL_IP"
echo "   Bolt URI: bolt://$EXTERNAL_IP:7687"
echo "   Browser: http://$EXTERNAL_IP:7474"
echo "   Username: neo4j"
echo "   Password: $NEO4J_PASSWORD"
echo ""
echo "⏳ Wait 1-2 minutes for Neo4j to start..."
echo ""
echo "🔐 For production, restrict firewall to Cloud Run IPs only!"
echo ""
echo "📝 Use this URI in your deployment:"
echo "   NEO4J_URI=bolt://$EXTERNAL_IP:7687"
echo ""
