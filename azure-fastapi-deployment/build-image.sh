#!/bin/bash
set -e

# Variables
VERSION="1.0.0"
IMAGE_NAME="fastapi-app"

echo "=== Iniciando Build ==="
echo "Building Docker image $IMAGE_NAME:$VERSION..."

# Build de la imagen
docker build -t $IMAGE_NAME:$VERSION .

echo "=== Tagging Image ==="
# Tag latest
docker tag $IMAGE_NAME:$VERSION $IMAGE_NAME:latest

echo "=== Build Completo ==="
echo "Imágenes creadas:"
docker images | grep $IMAGE_NAME
