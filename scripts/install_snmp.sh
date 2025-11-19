#!/bin/bash

# SNMP Installation and Configuration Script
# Tested on Ubuntu 22.04 LTS

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}SNMP Installation Script${NC}"
echo -e "${GREEN}========================================${NC}"

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Please run as root (use sudo)${NC}"
    exit 1
fi

# Update package list
echo -e "${YELLOW}[1/4] Updating package list...${NC}"
apt-get update -qq

# Install SNMP packages
echo -e "${YELLOW}[2/4] Installing SNMP packages...${NC}"
apt-get install -y -qq \
    snmp \
    snmpd \
    snmp-mibs-downloader \
    libsnmp-dev \
    snmp-mibs-downloader

# Stop snmpd if running
systemctl stop snmpd 2>/dev/null || true

# Configure SNMP
echo -e "${YELLOW}[3/4] Configuring SNMP...${NC}"

# Backup original config
if [ -f /etc/snmp/snmpd.conf ]; then
    cp /etc/snmp/snmpd.conf /etc/snmp/snmpd.conf.backup
fi

# Create SNMP configuration
cat > /etc/snmp/snmpd.conf << 'EOF'
# SNMP Configuration for 5G Core Management

# Agent Information
sysLocation    "5G Core Management System"
sysContact     "admin@open5gs.local"
sysServices    72

# Listen on all interfaces
agentAddress  udp:161,udp6:161

# Access Control
rocommunity public  default    -V systemonly
rocommunity public  127.0.0.1
rocommunity public  ::1

# Extended Access Control (more secure - uncomment for production)
# rouser authOnlyUser
# rwuser authPrivUser

# System Information
view   systemonly  included   .1.3.6.1.2.1.1
view   systemonly  included   .1.3.6.1.2.1.25.1.1

# Process Monitoring
proc  open5gs-amfd
proc  open5gs-smfd
proc  open5gs-upfd
proc  mongod

# Disk Monitoring
disk / 10000

# Load Average
load 12 14 14

# Pass-through scripts
pass .1.3.6.1.4.1.8072.2.255.1 /usr/bin/pass_persist .1.3.6.1.4.1.8072.2.255.1
pass .1.3.6.1.4.1.8072.2.255.2 /usr/bin/pass_persist .1.3.6.1.4.1.8072.2.255.2

# Traps (optional)
# trapsink     localhost public
# trap2sink    localhost:162 public
# informsink   localhost:162 public

# Logging
logging file /var/log/snmpd.log
EOF

# Enable MIBs
echo -e "${YELLOW}[4/4] Enabling MIBs...${NC}"
if ! grep -q "mibs :" /etc/snmp/snmp.conf 2>/dev/null; then
    echo "mibs :" >> /etc/snmp/snmp.conf
fi

# Download MIBs
download-mibs 2>/dev/null || echo -e "${YELLOW}Note: MIB download may require internet connection${NC}"

# Create systemd service override if needed
mkdir -p /etc/systemd/system/snmpd.service.d
cat > /etc/systemd/system/snmpd.service.d/override.conf << 'EOF'
[Service]
ExecStart=
ExecStart=/usr/sbin/snmpd -LS0-6d -f
EOF

# Reload systemd
systemctl daemon-reload

# Enable and start SNMP service
echo -e "${YELLOW}Starting SNMP service...${NC}"
systemctl enable snmpd
systemctl start snmpd

# Wait for service to start
sleep 3

# Check if SNMP is running
if systemctl is-active --quiet snmpd; then
    echo -e "${GREEN}✓ SNMP daemon is running${NC}"
else
    echo -e "${RED}✗ SNMP daemon failed to start${NC}"
    systemctl status snmpd
    exit 1
fi

# Test SNMP
echo -e "${YELLOW}Testing SNMP...${NC}"
sleep 2
if snmpget -v2c -c public localhost 1.3.6.1.2.1.1.1.0 > /dev/null 2>&1; then
    echo -e "${GREEN}✓ SNMP is responding to queries${NC}"
else
    echo -e "${YELLOW}⚠ SNMP may need a moment to fully start${NC}"
fi

# Display system information via SNMP
echo -e "${YELLOW}SNMP System Information:${NC}"
snmpget -v2c -c public localhost 1.3.6.1.2.1.1.1.0 2>/dev/null | head -1 || true
snmpget -v2c -c public localhost 1.3.6.1.2.1.1.5.0 2>/dev/null | head -1 || true

# Display installation info
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}SNMP Installation Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e "Service Status: $(systemctl is-active snmpd)"
echo -e "SNMP Port: 161 (UDP)"
echo -e "Community: public (read-only)"
echo -e "Config File: /etc/snmp/snmpd.conf"
echo -e ""
echo -e "${YELLOW}Test commands:${NC}"
echo -e "  snmpget -v2c -c public localhost 1.3.6.1.2.1.1.1.0"
echo -e "  snmpwalk -v2c -c public localhost 1.3.6.1.2.1.1"
echo -e "  snmptranslate -On 1.3.6.1.2.1.1.1.0"
echo -e ""
echo -e "${YELLOW}Monitor processes:${NC}"
echo -e "  snmpwalk -v2c -c public localhost 1.3.6.1.2.1.25.4.2.1.2"
echo -e "${GREEN}========================================${NC}"

