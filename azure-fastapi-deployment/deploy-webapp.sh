#!/bin/bash
set -e

# --- CONFIGURACIÓN ---
RESOURCE_GROUP="rg-fastapi-project"
PLAN_NAME="asp-fastapi"
# WEBAPP_NAME debe ser único.
WEBAPP_NAME="webapp-fastapi-$(date +%s)"
LOCATION="eastus"

# Intentar leer ACR_NAME del archivo generado anteriormente, o usar variable
if [ -f acr_name.txt ]; then
    ACR_NAME=$(cat acr_name.txt)
    echo "Usando ACR name detectado: $ACR_NAME"
else
    echo "Error: No se encontró acr_name.txt. Por favor edita este script y define ACR_NAME manualmente si no ejecutaste push-to-acr.sh o define la variable aquí."
    # ACR_NAME="tu_acr_name_aqui"
    exit 1
fi

IMAGE_NAME="fastapi-app"
VERSION="latest" # Usamos latest para el despliegue

echo "=== Desplegando Web App ==="

# 1. Crear Resource Group (si no existe ya)
echo "Verificando Resource Group..."
az group create --name $RESOURCE_GROUP --location $LOCATION

# 2. Crear App Service Plan
echo "Creando App Service Plan ($PLAN_NAME)..."
az appservice plan create --name $PLAN_NAME --resource-group $RESOURCE_GROUP --sku B1 --is-linux

# 3. Obtener credenciales de ACR
echo "Obteniendo credenciales de ACR..."
ACR_USERNAME=$(az acr credential show --name $ACR_NAME --query "username" -o tsv)
ACR_PASSWORD=$(az acr credential show --name $ACR_NAME --query "passwords[0].value" -o tsv)
ACR_LOGIN_SERVER=$(az acr show --name $ACR_NAME --query loginServer --output tsv)

FULL_IMAGE_NAME="$ACR_LOGIN_SERVER/$IMAGE_NAME:$VERSION"

# 4. Crear Web App
echo "Creando Web App ($WEBAPP_NAME)..."
az webapp create --resource-group $RESOURCE_GROUP \
    --plan $PLAN_NAME \
    --name $WEBAPP_NAME \
    --deployment-container-image-name $FULL_IMAGE_NAME

# 5. Configurar Puerto y Credenciales ACR en Web App
echo "Configurando Web App..."
az webapp config appsettings set --resource-group $RESOURCE_GROUP --name $WEBAPP_NAME --settings WEBSITES_PORT=8000
az webapp config container set --name $WEBAPP_NAME --resource-group $RESOURCE_GROUP \
    --docker-custom-image-name $FULL_IMAGE_NAME \
    --docker-registry-server-url "https://$ACR_LOGIN_SERVER" \
    --docker-registry-server-user $ACR_USERNAME \
    --docker-registry-server-password $ACR_PASSWORD

# 6. Habilitar CORS
echo "Habilitando CORS..."
az webapp cors add --resource-group $RESOURCE_GROUP --name $WEBAPP_NAME --allowed-origins "*"

# 7. Reiniciar para aplicar cambios
echo "Reiniciando Web App..."
az webapp restart --name $WEBAPP_NAME --resource-group $RESOURCE_GROUP

echo "=== Despliegue Finalizado ==="
echo "URL de la aplicación: http://$WEBAPP_NAME.azurewebsites.net"
echo "Endpoint de health: http://$WEBAPP_NAME.azurewebsites.net/health"
