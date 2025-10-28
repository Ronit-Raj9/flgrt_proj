#!/bin/bash

# Flagright Application Docker Startup Script

echo "🚀 Starting Flagright Application..."
echo ""

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "❌ Docker is not installed. Please install Docker first."
    exit 1
fi

# Check if .env file exists, if not create from example
if [ ! -f .env ]; then
    if [ -f .env.example ]; then
        echo "📝 Creating .env file from .env.example..."
        cp .env.example .env
        echo "⚠️  Please edit .env file with your Flagright API credentials if needed."
    fi
fi

# Stop any existing containers
echo "🛑 Stopping existing containers..."
docker compose down

# Build and start containers
echo "🔨 Building and starting containers..."
docker compose up --build -d

# Wait for services to be healthy
echo ""
echo "⏳ Waiting for services to be healthy..."
sleep 5

# Check service health
echo ""
echo "🏥 Checking service health..."
docker compose ps

echo ""
echo "✅ Application started successfully!"
echo ""
echo "📍 Access points:"
echo "   - Frontend: http://localhost:3000"
echo "   - Backend API: http://localhost:5000"
echo "   - Backend Health: http://localhost:5000/health"
echo "   - Neo4j Browser: http://localhost:7474"
echo ""
echo "🔐 Neo4j credentials:"
echo "   - Username: neo4j"
echo "   - Password: password123"
echo ""
echo "📊 View logs with: docker compose logs -f"
echo "🛑 Stop with: docker compose down"
echo ""
