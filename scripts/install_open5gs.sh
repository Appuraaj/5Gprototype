#!/bin/bash

# Open5GS Installation Script
# Tested on Ubuntu 22.04 LTS

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Open5GS Installation Script${NC}"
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
    libmongoc-dev \
    libbson-dev \
    libyaml-dev \
    libmicrohttpd-dev \
    libcurl4-openssl-dev \
    libnghttp2-dev \
    libtins-dev \
    libidn11-dev \
    libsctp-dev \
    libgnutls28-dev \
    libgcrypt-dev \
    libsctp-dev \
    libyaml-dev \
    libreadline-dev \
    libncurses5-dev \
    libtalloc-dev \
    meson \
    ninja-build

# Install additional dependencies
echo -e "${YELLOW}[3/8] Installing additional dependencies...${NC}"
apt-get install -y -qq \
    libsystemd-dev \
    libc-ares-dev \
    libcunit1-dev \
    libmemcached-dev \
    libevent-dev

# Clone Open5GS repository
OPEN5GS_DIR="/tmp/open5gs"
if [ -d "$OPEN5GS_DIR" ]; then
    echo -e "${YELLOW}[4/8] Open5GS directory exists, updating...${NC}"
    cd "$OPEN5GS_DIR"
    git pull
else
    echo -e "${YELLOW}[4/8] Cloning Open5GS repository...${NC}"
    git clone https://github.com/open5gs/open5gs.git "$OPEN5GS_DIR"
    cd "$OPEN5GS_DIR"
fi

# Build Open5GS
echo -e "${YELLOW}[5/8] Building Open5GS (this may take several minutes)...${NC}"
cd "$OPEN5GS_DIR"
meson setup build
cd build
ninja

# Install Open5GS
echo -e "${YELLOW}[6/8] Installing Open5GS...${NC}"
ninja install
ldconfig

# Create systemd service files
echo -e "${YELLOW}[7/8] Creating systemd service files...${NC}"

# Create open5gs user if it doesn't exist
if ! id "open5gs" &>/dev/null; then
    useradd -r -s /bin/false open5gs
fi

# Create directories
mkdir -p /etc/open5gs
mkdir -p /var/log/open5gs
mkdir -p /var/lib/open5gs
chown -R open5gs:open5gs /etc/open5gs
chown -R open5gs:open5gs /var/log/open5gs
chown -R open5gs:open5gs /var/lib/open5gs

# Copy configuration files if they don't exist
if [ ! -f /etc/open5gs/amf.yaml ]; then
    cp "$OPEN5GS_DIR/misc/configs/open5gs/amf.yaml" /etc/open5gs/ 2>/dev/null || true
fi
if [ ! -f /etc/open5gs/smf.yaml ]; then
    cp "$OPEN5GS_DIR/misc/configs/open5gs/smf.yaml" /etc/open5gs/ 2>/dev/null || true
fi
if [ ! -f /etc/open5gs/upf.yaml ]; then
    cp "$OPEN5GS_DIR/misc/configs/open5gs/upf.yaml" /etc/open5gs/ 2>/dev/null || true
fi

# Create systemd service for AMF
cat > /etc/systemd/system/open5gs-amfd.service << 'EOF'
[Unit]
Description=Open5GS AMF Daemon
After=network.target mongod.service

[Service]
Type=simple
User=open5gs
Group=open5gs
ExecStart=/usr/local/bin/open5gs-amfd
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

# Create systemd service for SMF
cat > /etc/systemd/system/open5gs-smfd.service << 'EOF'
[Unit]
Description=Open5GS SMF Daemon
After=network.target mongod.service

[Service]
Type=simple
User=open5gs
Group=open5gs
ExecStart=/usr/local/bin/open5gs-smfd
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

# Create systemd service for UPF
cat > /etc/systemd/system/open5gs-upfd.service << 'EOF'
[Unit]
Description=Open5GS UPF Daemon
After=network.target

[Service]
Type=simple
User=open5gs
Group=open5gs
ExecStart=/usr/local/bin/open5gs-upfd
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

# Create systemd service for UDM
cat > /etc/systemd/system/open5gs-udmd.service << 'EOF'
[Unit]
Description=Open5GS UDM Daemon
After=network.target mongod.service

[Service]
Type=simple
User=open5gs
Group=open5gs
ExecStart=/usr/local/bin/open5gs-udmd
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

# Create systemd service for AUSF
cat > /etc/systemd/system/open5gs-ausfd.service << 'EOF'
[Unit]
Description=Open5GS AUSF Daemon
After=network.target mongod.service

[Service]
Type=simple
User=open5gs
Group=open5gs
ExecStart=/usr/local/bin/open5gs-ausfd
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

# Create systemd service for PCF
cat > /etc/systemd/system/open5gs-pcfd.service << 'EOF'
[Unit]
Description=Open5GS PCF Daemon
After=network.target mongod.service

[Service]
Type=simple
User=open5gs
Group=open5gs
ExecStart=/usr/local/bin/open5gs-pcfd
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

# Reload systemd
systemctl daemon-reload

# Enable services (but don't start yet - configuration needed first)
echo -e "${YELLOW}[8/8] Enabling Open5GS services...${NC}"
systemctl enable open5gs-amfd
systemctl enable open5gs-smfd
systemctl enable open5gs-upfd
systemctl enable open5gs-udmd
systemctl enable open5gs-ausfd
systemctl enable open5gs-pcfd

# Verify installation
echo -e "${YELLOW}Verifying installation...${NC}"
if command -v open5gs-amfd &> /dev/null; then
    echo -e "${GREEN}✓ Open5GS binaries installed${NC}"
else
    echo -e "${RED}✗ Open5GS binaries not found${NC}"
    exit 1
fi

# Display installation info
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Open5GS Installation Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e "Binaries installed to: /usr/local/bin/"
echo -e "Config directory: /etc/open5gs/"
echo -e "Log directory: /var/log/open5gs/"
echo -e ""
echo -e "${YELLOW}Next steps:${NC}"
echo -e "1. Run: sudo bash scripts/configure_open5gs.sh"
echo -e "2. Then start services: sudo systemctl start open5gs-amfd open5gs-smfd open5gs-upfd"
echo -e "${GREEN}========================================${NC}"

