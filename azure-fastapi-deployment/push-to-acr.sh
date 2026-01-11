#!/bin/bash
set -e

# --- CONFIGURACIÓN ---
# IMPORTANTE: ACR_NAME debe ser globalmente único. Cambia este valor si falla por duplicado.
ACR_NAME="acrfastapi$(date +%s)" 
RESOURCE_GROUP="rg-fastapi-project"
LOCATION="eastus"
IMAGE_NAME="fastapi-app"
VERSION="1.0.0"

echo "=== Configurando Entorno Azure ==="

# Crear Resource Group
echo "Creando/Verificando Resource Group: $RESOURCE_GROUP..."
az group create --name $RESOURCE_GROUP --location $LOCATION

# Crear ACR
echo "Creando/Verificando ACR: $ACR_NAME..."
az acr create --resource-group $RESOURCE_GROUP --name $ACR_NAME --sku Basic --admin-enabled true

# Login ACR
echo "Iniciando sesión en ACR..."
az acr login --name $ACR_NAME

# Obtener Login Server
ACR_LOGIN_SERVER=$(az acr show --name $ACR_NAME --query loginServer --output tsv)
echo "ACR Login Server: $ACR_LOGIN_SERVER"

# Tagging
echo "=== Tagging para ACR ==="
docker tag $IMAGE_NAME:$VERSION $ACR_LOGIN_SERVER/$IMAGE_NAME:$VERSION
docker tag $IMAGE_NAME:latest $ACR_LOGIN_SERVER/$IMAGE_NAME:latest

# Push
echo "=== Subiendo imágenes a ACR ==="
echo "Pushing $IMAGE_NAME:$VERSION..."
docker push $ACR_LOGIN_SERVER/$IMAGE_NAME:$VERSION

echo "Pushing $IMAGE_NAME:latest..."
docker push $ACR_LOGIN_SERVER/$IMAGE_NAME:latest

# Verificación
echo "=== Verificando imágenes en ACR ==="
az acr repository list --name $ACR_NAME --output table
echo "Despliegue a ACR completado. Nombre del ACR: $ACR_NAME"
# Guardar nombre del ACR para el siguiente script (opcional, o el usuario lo copia)
echo $ACR_NAME > acr_name.txt
