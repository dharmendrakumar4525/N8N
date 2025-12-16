#!/bin/bash

echo "🚀 Starting n8n setup..."

# -----------------------------
# VARIABLES
# -----------------------------
N8N_PORT=5678
N8N_USER=admin
N8N_PASS=admin@123
SERVER_IP=$(curl -s http://checkip.amazonaws.com)
N8N_DATA_DIR=/home/ubuntu/.n8n

echo "🌍 Detected Public IP: $SERVER_IP"

# -----------------------------
# DOCKER CHECK & INSTALL
# -----------------------------
if ! command -v docker &> /dev/null
then
    echo "🐳 Docker not found. Installing Docker..."
    sudo apt update -y
    sudo apt install docker.io -y
    sudo systemctl start docker
    sudo systemctl enable docker
else
    echo "✅ Docker already installed"
fi

# -----------------------------
# ENSURE DOCKER GROUP (future safe)
# -----------------------------
if ! groups $USER | grep -q docker; then
    echo "🔐 Adding user to docker group (for next login)..."
    sudo usermod -aG docker $USER
fi

# -----------------------------
# STOP & REMOVE OLD CONTAINER
# -----------------------------
echo "🛑 Cleaning old n8n container (if any)..."
sudo docker stop n8n >/dev/null 2>&1 || true
sudo docker rm n8n >/dev/null 2>&1 || true

# -----------------------------
# CREATE & FIX PERMISSIONS
# -----------------------------
echo "📁 Preparing n8n data directory..."
sudo mkdir -p $N8N_DATA_DIR
sudo chown -R 1000:1000 $N8N_DATA_DIR
sudo chmod -R 755 $N8N_DATA_DIR

# -----------------------------
# RUN N8N CONTAINER
# -----------------------------
echo "🐳 Running n8n container..."
sudo docker run -d \
  --name n8n \
  --restart unless-stopped \
  -p ${N8N_PORT}:5678 \
  -e N8N_HOST=${SERVER_IP} \
  -e N8N_PORT=5678 \
  -e N8N_PROTOCOL=http \
  -e N8N_SECURE_COOKIE=false \
  -e NODE_ENV=production \
  -e N8N_BASIC_AUTH_ACTIVE=true \
  -e N8N_BASIC_AUTH_USER=${N8N_USER} \
  -e N8N_BASIC_AUTH_PASSWORD=${N8N_PASS} \
  -e WEBHOOK_URL=http://${SERVER_IP}:${N8N_PORT} \
  -v ${N8N_DATA_DIR}:/home/node/.n8n \
  n8nio/n8n

# -----------------------------
# FINAL STATUS
# -----------------------------
sleep 3
sudo docker ps | grep n8n

echo "✅ n8n setup completed!"
echo "🌐 Open: http://${SERVER_IP}:${N8N_PORT}"
echo "👤 Login: ${N8N_USER} / ${N8N_PASS}"
echo "ℹ️  Secure cookie disabled (HTTP mode)"
