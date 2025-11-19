#!/bin/bash

# Open5GS WebUI Installation Script
# Tested on Ubuntu 22.04 LTS

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Open5GS WebUI Installation Script${NC}"
echo -e "${GREEN}========================================${NC}"

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Please run as root (use sudo)${NC}"
    exit 1
fi

# Check if MongoDB is running
if ! systemctl is-active --quiet mongod; then
    echo -e "${RED}MongoDB is not running. Please install MongoDB first.${NC}"
    exit 1
fi

# Update package list
echo -e "${YELLOW}[1/7] Updating package list...${NC}"
apt-get update -qq

# Install Node.js and npm
echo -e "${YELLOW}[2/7] Installing Node.js and npm...${NC}"
if ! command -v node &> /dev/null; then
    curl -fsSL https://deb.nodesource.com/setup_18.x | bash -
    apt-get install -y -qq nodejs
else
    echo -e "${GREEN}Node.js already installed: $(node --version)${NC}"
fi

# Verify Node.js installation
NODE_VERSION=$(node --version)
NPM_VERSION=$(npm --version)
echo -e "${GREEN}✓ Node.js: $NODE_VERSION${NC}"
echo -e "${GREEN}✓ npm: $NPM_VERSION${NC}"

# Install additional dependencies
echo -e "${YELLOW}[3/7] Installing additional dependencies...${NC}"
apt-get install -y -qq git build-essential

# Clone Open5GS WebUI repository
WEBUI_DIR="/opt/open5gs-webui"
if [ -d "$WEBUI_DIR" ]; then
    echo -e "${YELLOW}[4/7] WebUI directory exists, updating...${NC}"
    cd "$WEBUI_DIR"
    git pull
else
    echo -e "${YELLOW}[4/7] Cloning Open5GS WebUI repository...${NC}"
    git clone https://github.com/open5gs/open5gs-webui.git "$WEBUI_DIR"
    cd "$WEBUI_DIR"
fi

# Install npm dependencies
echo -e "${YELLOW}[5/7] Installing npm dependencies (this may take a few minutes)...${NC}"
npm install --production

# Create environment file
echo -e "${YELLOW}[6/7] Creating environment configuration...${NC}"
cat > "$WEBUI_DIR/.env" << 'EOF'
# MongoDB connection
MONGODB_URL=mongodb://open5gs:open5gs123@localhost:27017/open5gs?authSource=open5gs

# WebUI settings
PORT=3000
NODE_ENV=production

# Session secret (change in production)
SESSION_SECRET=open5gs-webui-secret-key-change-in-production
EOF

# Create systemd service file
echo -e "${YELLOW}[7/7] Creating systemd service...${NC}"
cat > /etc/systemd/system/open5gs-webui.service << EOF
[Unit]
Description=Open5GS WebUI
After=network.target mongod.service

[Service]
Type=simple
User=open5gs
Group=open5gs
WorkingDirectory=$WEBUI_DIR
Environment=NODE_ENV=production
EnvironmentFile=$WEBUI_DIR/.env
ExecStart=/usr/bin/node $WEBUI_DIR/server.js
Restart=always
RestartSec=10
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

# Set permissions
chown -R open5gs:open5gs "$WEBUI_DIR"

# Reload systemd
systemctl daemon-reload

# Enable and start WebUI service
echo -e "${YELLOW}Starting WebUI service...${NC}"
systemctl enable open5gs-webui
systemctl start open5gs-webui

# Wait for service to start
sleep 5

# Check if WebUI is running
if systemctl is-active --quiet open5gs-webui; then
    echo -e "${GREEN}✓ WebUI service is running${NC}"
else
    echo -e "${RED}✗ WebUI service failed to start${NC}"
    systemctl status open5gs-webui
    exit 1
fi

# Get IP address
IP_ADDRESS=$(ip route get 1.1.1.1 | awk '{print $7; exit}' || echo "127.0.0.1")

# Verify WebUI is accessible
echo -e "${YELLOW}Verifying WebUI accessibility...${NC}"
sleep 3
if curl -s -o /dev/null -w "%{http_code}" "http://localhost:3000" | grep -q "200\|301\|302"; then
    echo -e "${GREEN}✓ WebUI is accessible${NC}"
else
    echo -e "${YELLOW}⚠ WebUI may still be starting up${NC}"
fi

# Display installation info
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}WebUI Installation Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e "Service Status: $(systemctl is-active open5gs-webui)"
echo -e "WebUI URL: http://$IP_ADDRESS:3000"
echo -e "WebUI URL (localhost): http://localhost:3000"
echo -e ""
echo -e "${YELLOW}Default credentials:${NC}"
echo -e "Username: admin"
echo -e "Password: admin"
echo -e "${YELLOW}(Change on first login!)${NC}"
echo -e ""
echo -e "Installation directory: $WEBUI_DIR"
echo -e "Logs: sudo journalctl -u open5gs-webui -f"
echo -e "${GREEN}========================================${NC}"

