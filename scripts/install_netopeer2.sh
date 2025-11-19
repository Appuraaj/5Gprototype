#!/bin/bash

# Netopeer2 NETCONF Server Installation Script
# Tested on Ubuntu 22.04 LTS

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Netopeer2 Installation Script${NC}"
echo -e "${GREEN}========================================${NC}"

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Please run as root (use sudo)${NC}"
    exit 1
fi

# Update package list
echo -e "${YELLOW}[1/8] Updating package list...${NC}"
apt-get update -qq

# Install build dependencies
echo -e "${YELLOW}[2/8] Installing build dependencies...${NC}"
apt-get install -y -qq \
    build-essential \
    git \
    cmake \
    pkg-config \
    libssl-dev \
    libssh-dev \
    libyang-dev \
    libnetconf2-dev \
    libsysrepo-dev \
    libev-dev \
    libpcre2-dev \
    libcmocka-dev \
    doxygen \
    graphviz

# Install additional dependencies
apt-get install -y -qq \
    libpcre3-dev \
    zlib1g-dev \
    libavl-dev \
    libprotobuf-c-dev \
    protobuf-c-compiler

# Clone and build libyang
echo -e "${YELLOW}[3/8] Building libyang...${NC}"
LIBYANG_DIR="/tmp/libyang"
if [ -d "$LIBYANG_DIR" ]; then
    cd "$LIBYANG_DIR"
    git pull
else
    git clone https://github.com/CESNET/libyang.git "$LIBYANG_DIR"
    cd "$LIBYANG_DIR"
fi

git checkout v2.1.0 2>/dev/null || git checkout master
mkdir -p build
cd build
cmake -DCMAKE_BUILD_TYPE=Release -DENABLE_BUILD_TESTS=OFF ..
make -j$(nproc)
make install
ldconfig

# Clone and build sysrepo
echo -e "${YELLOW}[4/8] Building sysrepo...${NC}"
SYSREPO_DIR="/tmp/sysrepo"
if [ -d "$SYSREPO_DIR" ]; then
    cd "$SYSREPO_DIR"
    git pull
else
    git clone https://github.com/sysrepo/sysrepo.git "$SYSREPO_DIR"
    cd "$SYSREPO_DIR"
fi

git checkout v2.2.0 2>/dev/null || git checkout master
mkdir -p build
cd build
cmake -DCMAKE_BUILD_TYPE=Release -DENABLE_TESTS=OFF -DREPOSITORY_LOC=/etc/sysrepo ..
make -j$(nproc)
make install
ldconfig

# Initialize sysrepo
echo -e "${YELLOW}[5/8] Initializing sysrepo...${NC}"
sysrepoctl --version || {
    echo -e "${YELLOW}Initializing sysrepo datastore...${NC}"
    mkdir -p /etc/sysrepo
    sysrepocfg --import=/dev/null --datastore=startup || true
}

# Clone and build libnetconf2
echo -e "${YELLOW}[6/8] Building libnetconf2...${NC}"
LIBNETCONF2_DIR="/tmp/libnetconf2"
if [ -d "$LIBNETCONF2_DIR" ]; then
    cd "$LIBNETCONF2_DIR"
    git pull
else
    git clone https://github.com/CESNET/libnetconf2.git "$LIBNETCONF2_DIR"
    cd "$LIBNETCONF2_DIR"
fi

git checkout v2.1.0 2>/dev/null || git checkout master
mkdir -p build
cd build
cmake -DCMAKE_BUILD_TYPE=Release -DENABLE_BUILD_TESTS=OFF ..
make -j$(nproc)
make install
ldconfig

# Clone and build netopeer2
echo -e "${YELLOW}[7/8] Building netopeer2-server...${NC}"
NETOPEER2_DIR="/tmp/netopeer2"
if [ -d "$NETOPEER2_DIR" ]; then
    cd "$NETOPEER2_DIR"
    git pull
else
    git clone https://github.com/CESNET/netopeer2.git "$NETOPEER2_DIR"
    cd "$NETOPEER2_DIR"
fi

git checkout v2.1.0 2>/dev/null || git checkout master
mkdir -p build
cd build
cmake -DCMAKE_BUILD_TYPE=Release -DGENERATE_HOSTKEY=ON -DMERGE_LISTEN_CONFIG=ON ..
make -j$(nproc)
make install

# Install default YANG models
echo -e "${YELLOW}[8/8] Installing default YANG models...${NC}"
netopeer2-server -i || echo -e "${YELLOW}Note: Some models may already be installed${NC}"

# Create systemd service file
echo -e "${YELLOW}Creating systemd service...${NC}"
cat > /etc/systemd/system/netopeer2-server.service << 'EOF'
[Unit]
Description=Netopeer2 NETCONF Server
After=network.target syslog.target

[Service]
Type=simple
ExecStart=/usr/local/bin/netopeer2-server
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

# Reload systemd
systemctl daemon-reload

# Enable and start netopeer2-server
echo -e "${YELLOW}Starting netopeer2-server...${NC}"
systemctl enable netopeer2-server
systemctl start netopeer2-server

# Wait for service to start
sleep 3

# Check if service is running
if systemctl is-active --quiet netopeer2-server; then
    echo -e "${GREEN}✓ netopeer2-server is running${NC}"
else
    echo -e "${RED}✗ netopeer2-server failed to start${NC}"
    systemctl status netopeer2-server
    exit 1
fi

# Create directories for YANG models
mkdir -p /usr/local/share/yang/modules
mkdir -p /etc/netopeer2-server

# Verify installation
echo -e "${YELLOW}Verifying installation...${NC}"
if command -v netopeer2-server &> /dev/null; then
    echo -e "${GREEN}✓ netopeer2-server installed${NC}"
else
    echo -e "${RED}✗ netopeer2-server not found${NC}"
    exit 1
fi

if command -v netopeer2-cli &> /dev/null; then
    echo -e "${GREEN}✓ netopeer2-cli installed${NC}"
else
    echo -e "${YELLOW}⚠ netopeer2-cli not found (optional)${NC}"
fi

# Display installation info
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Netopeer2 Installation Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e "Service Status: $(systemctl is-active netopeer2-server)"
echo -e "NETCONF Port: 830"
echo -e "YANG Models: /usr/local/share/yang/modules/"
echo -e ""
echo -e "${YELLOW}Test connection:${NC}"
echo -e "  netopeer2-cli -h localhost -p 830"
echo -e ""
echo -e "${YELLOW}Load YANG model:${NC}"
echo -e "  sysrepoctl -i <path-to-yang-file>"
echo -e ""
echo -e "${YELLOW}List loaded models:${NC}"
echo -e "  sysrepoctl -l"
echo -e "${GREEN}========================================${NC}"

