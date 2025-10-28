#!/bin/bash

# Flagright Application Docker Stop Script

echo "🛑 Stopping Flagright Application..."
echo ""

# Stop containers
docker compose down

echo ""
echo "✅ Application stopped successfully!"
echo ""
echo "💡 To remove volumes (database data), run: docker compose down -v"
echo ""
