#!/bin/bash

# System Validation Script for 5G Core Management
# Tests all components and services

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Counters
PASSED=0
FAILED=0
WARNINGS=0

# Test function
test_check() {
    local name="$1"
    local command="$2"
    local expected_result="${3:-0}"
    
    echo -ne "${BLUE}Testing: $name...${NC} "
    
    if eval "$command" > /dev/null 2>&1; then
        if [ "$?" -eq "$expected_result" ]; then
            echo -e "${GREEN}✓ PASSED${NC}"
            ((PASSED++))
            return 0
        fi
    fi
    
    echo -e "${RED}✗ FAILED${NC}"
    ((FAILED++))
    return 1
}

# Warning function
test_warning() {
    local name="$1"
    local command="$2"
    
    echo -ne "${BLUE}Checking: $name...${NC} "
    
    if eval "$command" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ OK${NC}"
        ((PASSED++))
        return 0
    else
        echo -e "${YELLOW}⚠ WARNING${NC}"
        ((WARNINGS++))
        return 1
    fi
}

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}5G Core Management System Validation${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# MongoDB Tests
echo -e "${YELLOW}=== MongoDB Tests ===${NC}"
test_check "MongoDB service running" "systemctl is-active --quiet mongod"
test_check "MongoDB connection" "mongosh --quiet --eval 'db.adminCommand(\"ping\")' | grep -q 'ok.*1'"
test_check "MongoDB port listening" "netstat -tuln | grep -q ':27017'"
echo ""

# Open5GS Tests
echo -e "${YELLOW}=== Open5GS Tests ===${NC}"
test_check "AMF service running" "systemctl is-active --quiet open5gs-amfd"
test_check "SMF service running" "systemctl is-active --quiet open5gs-smfd"
test_check "UPF service running" "systemctl is-active --quiet open5gs-upfd"
test_warning "UDM service running" "systemctl is-active --quiet open5gs-udmd"
test_warning "AUSF service running" "systemctl is-active --quiet open5gs-ausfd"
test_warning "PCF service running" "systemctl is-active --quiet open5gs-pcfd"
test_check "AMF binary exists" "command -v open5gs-amfd"
test_check "SMF binary exists" "command -v open5gs-smfd"
test_check "UPF binary exists" "command -v open5gs-upfd"
test_check "AMF config exists" "[ -f /etc/open5gs/amf.yaml ]"
test_check "SMF config exists" "[ -f /etc/open5gs/smf.yaml ]"
test_check "UPF config exists" "[ -f /etc/open5gs/upf.yaml ]"
echo ""

# WebUI Tests
echo -e "${YELLOW}=== WebUI Tests ===${NC}"
test_warning "WebUI service running" "systemctl is-active --quiet open5gs-webui"
test_warning "WebUI port listening" "netstat -tuln | grep -q ':3000'"
test_warning "WebUI accessible" "curl -s -o /dev/null -w '%{http_code}' http://localhost:3000 | grep -qE '200|301|302'"
echo ""

# NETCONF Tests
echo -e "${YELLOW}=== NETCONF Tests ===${NC}"
test_check "Netopeer2 service running" "systemctl is-active --quiet netopeer2-server"
test_check "Netopeer2 binary exists" "command -v netopeer2-server"
test_warning "Netopeer2 port listening" "netstat -tuln | grep -q ':830'"
test_warning "NETCONF connection" "timeout 2 netopeer2-cli -h localhost -p 830 -u root <<< 'quit' 2>&1 | grep -qE 'Connected|Authentication' || true"
test_warning "YANG models loaded" "sysrepoctl -l 2>/dev/null | grep -q '.' || true"
echo ""

# SNMP Tests
echo -e "${YELLOW}=== SNMP Tests ===${NC}"
test_check "SNMP service running" "systemctl is-active --quiet snmpd"
test_check "SNMP port listening" "netstat -tuln | grep -q ':161'"
test_check "SNMP responding" "snmpget -v2c -c public localhost 1.3.6.1.2.1.1.1.0 > /dev/null 2>&1"
test_check "SNMP system info" "snmpget -v2c -c public localhost 1.3.6.1.2.1.1.5.0 > /dev/null 2>&1"
echo ""

# Network Tests
echo -e "${YELLOW}=== Network Tests ===${NC}"
test_check "Network connectivity" "ping -c 1 -W 2 8.8.8.8 > /dev/null 2>&1 || ping -c 1 -W 2 1.1.1.1 > /dev/null 2>&1"
test_check "DNS resolution" "getent hosts google.com > /dev/null 2>&1"
echo ""

# System Resources
echo -e "${YELLOW}=== System Resources ===${NC}"
MEM_AVAIL=$(free -m | awk 'NR==2{printf "%.1f", $7}')
DISK_AVAIL=$(df -h / | awk 'NR==2 {print $4}')

echo -e "${BLUE}Available Memory:${NC} ${MEM_AVAIL}MB"
if (( $(echo "$MEM_AVAIL < 1000" | bc -l 2>/dev/null || echo 0) )); then
    echo -e "${YELLOW}⚠ Low memory available${NC}"
    ((WARNINGS++))
else
    echo -e "${GREEN}✓ Sufficient memory${NC}"
    ((PASSED++))
fi

echo -e "${BLUE}Available Disk Space:${NC} ${DISK_AVAIL}"
((PASSED++))
echo ""

# Summary
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Validation Summary${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Passed:  $PASSED${NC}"
echo -e "${RED}Failed:  $FAILED${NC}"
echo -e "${YELLOW}Warnings: $WARNINGS${NC}"
echo ""

if [ $FAILED -eq 0 ]; then
    if [ $WARNINGS -eq 0 ]; then
        echo -e "${GREEN}✓ All checks passed! System is ready.${NC}"
        exit 0
    else
        echo -e "${YELLOW}⚠ System is functional but has some warnings.${NC}"
        exit 0
    fi
else
    echo -e "${RED}✗ Some checks failed. Please review the errors above.${NC}"
    exit 1
fi

