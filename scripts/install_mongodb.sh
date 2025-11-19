#!/bin/bash

# MongoDB Installation Script for Open5GS
# Tested on Ubuntu 22.04 LTS

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}MongoDB Installation Script${NC}"
echo -e "${GREEN}========================================${NC}"

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Please run as root (use sudo)${NC}"
    exit 1
fi

# Update package list
echo -e "${YELLOW}[1/6] Updating package list...${NC}"
apt-get update -qq

# Install prerequisites
echo -e "${YELLOW}[2/6] Installing prerequisites...${NC}"
apt-get install -y -qq wget curl gnupg2 software-properties-common apt-transport-https ca-certificates

# Add MongoDB GPG key
echo -e "${YELLOW}[3/6] Adding MongoDB GPG key...${NC}"
if [ ! -f /usr/share/keyrings/mongodb-server-7.0.gpg ]; then
    curl -fsSL https://pgp.mongodb.com/server-7.0.asc | \
        gpg -o /usr/share/keyrings/mongodb-server-7.0.gpg \
        --dearmor
fi

# Add MongoDB repository
echo -e "${YELLOW}[4/6] Adding MongoDB repository...${NC}"
if [ ! -f /etc/apt/sources.list.d/mongodb-org-7.0.list ]; then
    echo "deb [ arch=amd64,arm64 signed-by=/usr/share/keyrings/mongodb-server-7.0.gpg ] https://repo.mongodb.org/apt/ubuntu jammy/mongodb-org/7.0 multiverse" | \
        tee /etc/apt/sources.list.d/mongodb-org-7.0.list
fi

# Update package list again
apt-get update -qq

# Install MongoDB
echo -e "${YELLOW}[5/6] Installing MongoDB 7.0...${NC}"
apt-get install -y -qq mongodb-org

# Configure MongoDB
echo -e "${YELLOW}[6/6] Configuring MongoDB...${NC}"

# Create data and log directories if they don't exist
mkdir -p /var/lib/mongodb
mkdir -p /var/log/mongodb
chown -R mongodb:mongodb /var/lib/mongodb
chown -R mongodb:mongodb /var/log/mongodb

# Enable and start MongoDB service
echo -e "${YELLOW}Starting MongoDB service...${NC}"
systemctl enable mongod
systemctl start mongod

# Wait for MongoDB to start
sleep 5

# Check if MongoDB is running
if systemctl is-active --quiet mongod; then
    echo -e "${GREEN}✓ MongoDB service is running${NC}"
else
    echo -e "${RED}✗ MongoDB service failed to start${NC}"
    systemctl status mongod
    exit 1
fi

# Create admin user and Open5GS database
echo -e "${YELLOW}Setting up MongoDB databases...${NC}"
mongosh --quiet --eval "
    use admin;
    db.createUser({
        user: 'admin',
        pwd: 'admin123',
        roles: [{ role: 'root', db: 'admin' }]
    });
    
    use open5gs;
    db.createUser({
        user: 'open5gs',
        pwd: 'open5gs123',
        roles: [{ role: 'readWrite', db: 'open5gs' }]
    });
    
    print('MongoDB users created successfully');
" || echo -e "${YELLOW}Note: Users may already exist${NC}"

# Verify MongoDB installation
echo -e "${YELLOW}Verifying MongoDB installation...${NC}"
if mongosh --quiet --eval "db.adminCommand('ping')" | grep -q "ok.*1"; then
    echo -e "${GREEN}✓ MongoDB is responding to ping${NC}"
else
    echo -e "${RED}✗ MongoDB is not responding${NC}"
    exit 1
fi

# Display MongoDB version
MONGO_VERSION=$(mongod --version | head -n 1)
echo -e "${GREEN}✓ Installed: $MONGO_VERSION${NC}"

# Display connection info
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}MongoDB Installation Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e "Service Status: $(systemctl is-active mongod)"
echo -e "Connection: mongodb://localhost:27017"
echo -e "Admin User: admin/admin123"
echo -e "Open5GS User: open5gs/open5gs123"
echo -e "${GREEN}========================================${NC}"

