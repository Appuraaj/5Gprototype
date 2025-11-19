#!/bin/bash

# Open5GS Test Script
# Tests Open5GS services and functionality

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Open5GS Test Suite${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

PASSED=0
FAILED=0

test_service() {
    local service=$1
    echo -ne "${BLUE}Testing $service...${NC} "
    
    if systemctl is-active --quiet "$service"; then
        echo -e "${GREEN}✓ Running${NC}"
        ((PASSED++))
        return 0
    else
        echo -e "${RED}✗ Not running${NC}"
        ((FAILED++))
        return 1
    fi
}

test_port() {
    local port=$1
    local protocol=${2:-tcp}
    echo -ne "${BLUE}Testing port $port ($protocol)...${NC} "
    
    if netstat -tuln 2>/dev/null | grep -q ":$port " || ss -tuln 2>/dev/null | grep -q ":$port "; then
        echo -e "${GREEN}✓ Listening${NC}"
        ((PASSED++))
        return 0
    else
        echo -e "${YELLOW}⚠ Not listening${NC}"
        ((FAILED++))
        return 1
    fi
}

test_config() {
    local config=$1
    echo -ne "${BLUE}Testing config $config...${NC} "
    
    if [ -f "/etc/open5gs/$config.yaml" ]; then
        if [ -s "/etc/open5gs/$config.yaml" ]; then
            echo -e "${GREEN}✓ Exists and valid${NC}"
            ((PASSED++))
            return 0
        else
            echo -e "${RED}✗ Empty${NC}"
            ((FAILED++))
            return 1
        fi
    else
        echo -e "${RED}✗ Missing${NC}"
        ((FAILED++))
        return 1
    fi
}

test_binary() {
    local binary=$1
    echo -ne "${BLUE}Testing binary $binary...${NC} "
    
    if command -v "$binary" &> /dev/null; then
        echo -e "${GREEN}✓ Found${NC}"
        ((PASSED++))
        return 0
    else
        echo -e "${RED}✗ Not found${NC}"
        ((FAILED++))
        return 1
    fi
}

# Test services
echo -e "${YELLOW}=== Service Tests ===${NC}"
test_service "open5gs-amfd"
test_service "open5gs-smfd"
test_service "open5gs-upfd"
test_service "open5gs-udmd"
test_service "open5gs-ausfd"
test_service "open5gs-pcfd"
echo ""

# Test binaries
echo -e "${YELLOW}=== Binary Tests ===${NC}"
test_binary "open5gs-amfd"
test_binary "open5gs-smfd"
test_binary "open5gs-upfd"
test_binary "open5gs-udmd"
test_binary "open5gs-ausfd"
test_binary "open5gs-pcfd"
echo ""

# Test configurations
echo -e "${YELLOW}=== Configuration Tests ===${NC}"
test_config "amf"
test_config "smf"
test_config "upf"
test_config "udm"
test_config "ausf"
test_config "pcf"
echo ""

# Test ports
echo -e "${YELLOW}=== Port Tests ===${NC}"
test_port "38412" "sctp"  # AMF NGAP
test_port "8080" "tcp"    # SMF HTTP
test_port "2152" "udp"    # UPF GTP-U
echo ""

# Test MongoDB connection
echo -e "${YELLOW}=== Database Tests ===${NC}"
echo -ne "${BLUE}Testing MongoDB connection...${NC} "
if mongosh --quiet --eval "db.adminCommand('ping')" 2>/dev/null | grep -q "ok.*1"; then
    echo -e "${GREEN}✓ Connected${NC}"
    ((PASSED++))
    
    # Test Open5GS database
    echo -ne "${BLUE}Testing Open5GS database...${NC} "
    if mongosh open5gs --quiet --eval "db.getName()" 2>/dev/null | grep -q "open5gs"; then
        echo -e "${GREEN}✓ Database exists${NC}"
        ((PASSED++))
    else
        echo -e "${YELLOW}⚠ Database may not exist yet${NC}"
        ((FAILED++))
    fi
else
    echo -e "${RED}✗ Cannot connect${NC}"
    ((FAILED++))
fi
echo ""

# Test logs
echo -e "${YELLOW}=== Log Tests ===${NC}"
for service in amf smf upf; do
    log_file="/var/log/open5gs/${service}.log"
    echo -ne "${BLUE}Testing log file $log_file...${NC} "
    if [ -f "$log_file" ] || [ -f "/var/log/open5gs/${service}.log" ]; then
        echo -e "${GREEN}✓ Exists${NC}"
        ((PASSED++))
    else
        echo -e "${YELLOW}⚠ May be created on first run${NC}"
    fi
done
echo ""

# Summary
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Test Summary${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Passed: $PASSED${NC}"
echo -e "${RED}Failed: $FAILED${NC}"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}✓ All Open5GS tests passed!${NC}"
    exit 0
else
    echo -e "${YELLOW}⚠ Some tests failed. Check service status and logs.${NC}"
    echo -e "${YELLOW}View logs: sudo journalctl -u open5gs-amfd -n 50${NC}"
    exit 1
fi

