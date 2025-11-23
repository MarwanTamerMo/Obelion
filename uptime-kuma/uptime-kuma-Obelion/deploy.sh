#!/bin/bash
set -e

cd /opt/frontend

echo "Pulling latest Docker image..."
docker compose pull

echo "Stopping existing containers..."
docker compose down

echo "Starting new containers..."
docker compose up -d

echo "Cleaning up old images..."
docker image prune -f

echo "Deployment completed successfully at $(date)"