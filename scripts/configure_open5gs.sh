#!/bin/bash

# Open5GS Configuration Script
# Configures AMF, SMF, UPF, UDM, AUSF, PCF

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Open5GS Configuration Script${NC}"
echo -e "${GREEN}========================================${NC}"

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Please run as root (use sudo)${NC}"
    exit 1
fi

# Check if Open5GS is installed
if ! command -v open5gs-amfd &> /dev/null; then
    echo -e "${RED}Open5GS is not installed. Please run install_open5gs.sh first.${NC}"
    exit 1
fi

# Get hostname and IP
HOSTNAME=$(hostname)
IP_ADDRESS=$(ip route get 1.1.1.1 | awk '{print $7; exit}' || echo "127.0.0.1")

echo -e "${YELLOW}Detected IP Address: $IP_ADDRESS${NC}"
echo -e "${YELLOW}Hostname: $HOSTNAME${NC}"

# Configure AMF
echo -e "${YELLOW}[1/6] Configuring AMF...${NC}"
cat > /etc/open5gs/amf.yaml << EOF
amf:
    free5gc_name: Open5GS
    ngap:
      - addr: $IP_ADDRESS
    guami:
      - plmn_id:
          mcc: 001
          mnc: 01
        amf_id:
          region: 2
          set: 1
    tai:
      - plmn_id:
          mcc: 001
          mnc: 01
        tac: 1
    plmn_support:
      - plmn_id:
          mcc: 001
          mnc: 01
        s_nssai:
          - sst: 1
    security:
        integrity_order : [ NIA2, NIA1, NIA3 ]
        ciphering_order : [ NEA0, NEA1, NEA2 ]
    network_name:
        full: Open5GS
    sbi:
      - addr: $IP_ADDRESS
        port: 7777
    ngap:
      - addr: $IP_ADDRESS
    metrics:
      addr: $IP_ADDRESS
      port: 9090

parameter:
    max:
        ue: 1024
    guami:
      - plmn_id:
          mcc: 001
          mnc: 01
        amf_id:
          region: 2
          set: 1
    tai:
      - plmn_id:
          mcc: 001
          mnc: 01
        tac: 1
    plmn_support:
      - plmn_id:
          mcc: 001
          mnc: 01
        s_nssai:
          - sst: 1
    integrity_order : [ NIA2, NIA1, NIA3 ]
    ciphering_order : [ NEA0, NEA1, NEA2 ]

time:
    log:
        file: /var/log/open5gs/amf.log
        level: info
EOF

# Configure SMF
echo -e "${YELLOW}[2/6] Configuring SMF...${NC}"
cat > /etc/open5gs/smf.yaml << EOF
smf:
    sbi:
      - addr: $IP_ADDRESS
        port: 7777
    pfcp:
      - addr: $IP_ADDRESS
    gtpc:
      - addr: $IP_ADDRESS
    subnet:
      - addr: 10.45.0.1/16
      - addr: 2001:db8:cafe::1/48
    dns:
      - 8.8.8.8
      - 8.8.4.4
    dns6:
      - 2001:4860:4860::8888
      - 2001:4860:4860::8844

parameter:
    max:
        ue: 1024
    free5gc_name: Open5GS
    pfcp:
      - addr: $IP_ADDRESS
    subnet:
      - addr: 10.45.0.1/16
      - addr: 2001:db8:cafe::1/48
    dns:
      - 8.8.8.8
      - 8.8.4.4
    dns6:
      - 2001:4860:4860::8888
      - 2001:4860:4860::8844

time:
    log:
        file: /var/log/open5gs/smf.log
        level: info
EOF

# Configure UPF
echo -e "${YELLOW}[3/6] Configuring UPF...${NC}"
cat > /etc/open5gs/upf.yaml << EOF
upf:
    pfcp:
      - addr: $IP_ADDRESS
    gtpu:
      - addr: $IP_ADDRESS
    subnet:
      - addr: 10.45.0.1/16
      - addr: 2001:db8:cafe::1/48

parameter:
    max:
        ue: 1024
    pfcp:
      - addr: $IP_ADDRESS
    gtpu:
      - addr: $IP_ADDRESS
    subnet:
      - addr: 10.45.0.1/16
      - addr: 2001:db8:cafe::1/48

time:
    log:
        file: /var/log/open5gs/upf.log
        level: info
EOF

# Configure UDM
echo -e "${YELLOW}[4/6] Configuring UDM...${NC}"
cat > /etc/open5gs/udm.yaml << EOF
udm:
    sbi:
      - addr: $IP_ADDRESS
        port: 7777

parameter:
    max:
        ue: 1024
    free5gc_name: Open5GS

time:
    log:
        file: /var/log/open5gs/udm.log
        level: info
EOF

# Configure AUSF
echo -e "${YELLOW}[5/6] Configuring AUSF...${NC}"
cat > /etc/open5gs/ausf.yaml << EOF
ausf:
    sbi:
      - addr: $IP_ADDRESS
        port: 7777

parameter:
    max:
        ue: 1024
    free5gc_name: Open5GS

time:
    log:
        file: /var/log/open5gs/ausf.log
        level: info
EOF

# Configure PCF
echo -e "${YELLOW}[6/6] Configuring PCF...${NC}"
cat > /etc/open5gs/pcf.yaml << EOF
pcf:
    sbi:
      - addr: $IP_ADDRESS
        port: 7777

parameter:
    max:
        ue: 1024
    free5gc_name: Open5GS

time:
    log:
        file: /var/log/open5gs/pcf.log
        level: info
EOF

# Set proper permissions
chown -R open5gs:open5gs /etc/open5gs
chmod 644 /etc/open5gs/*.yaml

# Create MongoDB connection string in environment
echo -e "${YELLOW}Configuring MongoDB connection...${NC}"
# MongoDB connection is typically configured in the YAML files or via environment variables

# Verify configuration files
echo -e "${YELLOW}Verifying configuration files...${NC}"
for config in amf smf upf udm ausf pcf; do
    if [ -f "/etc/open5gs/${config}.yaml" ]; then
        echo -e "${GREEN}✓ ${config}.yaml configured${NC}"
    else
        echo -e "${RED}✗ ${config}.yaml missing${NC}"
    fi
done

# Display configuration summary
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Open5GS Configuration Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e "Configuration files: /etc/open5gs/"
echo -e "IP Address: $IP_ADDRESS"
echo -e "PLMN: MCC=001, MNC=01"
echo -e ""
echo -e "${YELLOW}Next steps:${NC}"
echo -e "1. Start services:"
echo -e "   sudo systemctl start open5gs-udmd"
echo -e "   sudo systemctl start open5gs-ausfd"
echo -e "   sudo systemctl start open5gs-pcfd"
echo -e "   sudo systemctl start open5gs-amfd"
echo -e "   sudo systemctl start open5gs-smfd"
echo -e "   sudo systemctl start open5gs-upfd"
echo -e ""
echo -e "2. Check status:"
echo -e "   sudo systemctl status open5gs-amfd"
echo -e "${GREEN}========================================${NC}"

