#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE_NAME="${1:-mcr.microsoft.com/azure-databases/data-api-builder:latest}"
CONTAINER_NAME="dab-mcp-server"
CONFIG_FILE="${SCRIPT_DIR}/dab-config.json"
ENV_FILE="${SCRIPT_DIR}/.env"

if [[ ! -f "${CONFIG_FILE}" ]]; then
  echo "ERROR: dab-config.json not found at ${CONFIG_FILE}"
  exit 1
fi

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "ERROR: .env not found at ${ENV_FILE}"
  exit 1
fi

# Stop and remove existing container if present
if docker ps -a --format '{{.Names}}' | grep -qx "${CONTAINER_NAME}"; then
  echo "Stopping existing ${CONTAINER_NAME}..."
  docker rm -f "${CONTAINER_NAME}" >/dev/null
fi

echo "Starting ${CONTAINER_NAME} using image ${IMAGE_NAME}..."
docker run -d \
  --name "${CONTAINER_NAME}" \
  --restart unless-stopped \
  -p 127.0.0.1:5000:5000 \
  --env-file "${ENV_FILE}" \
  -v "${CONFIG_FILE}:/App/dab-config.json:ro" \
  "${IMAGE_NAME}"

# Connect to neogen_backend if it exists so neogen-app-1 can resolve dab-mcp-server
if docker network inspect neogen_backend >/dev/null 2>&1; then
  docker network connect neogen_backend "${CONTAINER_NAME}"
  echo "Connected ${CONTAINER_NAME} to neogen_backend network."
fi

echo "DAB MCP Server is running!"
echo "  MCP endpoint : http://127.0.0.1:5000/mcp"
echo "  Health check : http://127.0.0.1:5000/health"
echo "  Logs         : docker logs -f ${CONTAINER_NAME}"
