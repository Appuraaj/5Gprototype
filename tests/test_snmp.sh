#!/bin/bash

# SNMP Test Script
# Tests SNMP daemon and functionality

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}SNMP Test Suite${NC}"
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
    local protocol=${2:-udp}
    echo -ne "${BLUE}Testing SNMP port $port ($protocol)...${NC} "
    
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

test_snmp_command() {
    local cmd=$1
    local description=$2
    echo -ne "${BLUE}Testing $description...${NC} "
    
    if eval "$cmd" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ Success${NC}"
        ((PASSED++))
        return 0
    else
        echo -e "${RED}✗ Failed${NC}"
        ((FAILED++))
        return 1
    fi
}

test_snmp_output() {
    local cmd=$1
    local description=$2
    echo -ne "${BLUE}Testing $description...${NC} "
    
    output=$(eval "$cmd" 2>&1)
    if [ $? -eq 0 ] && [ -n "$output" ]; then
        echo -e "${GREEN}✓ Success${NC}"
        echo -e "  ${YELLOW}Output:${NC} $(echo "$output" | head -1 | cut -c1-60)..."
        ((PASSED++))
        return 0
    else
        echo -e "${RED}✗ Failed${NC}"
        ((FAILED++))
        return 1
    fi
}

# Test service
echo -e "${YELLOW}=== Service Tests ===${NC}"
test_service "snmpd"
echo ""

# Test port
echo -e "${YELLOW}=== Port Tests ===${NC}"
test_port "161" "udp"
echo ""

# Test SNMP commands
echo -e "${YELLOW}=== SNMP Command Tests ===${NC}"

# Test snmpget
test_snmp_output \
    "snmpget -v2c -c public localhost 1.3.6.1.2.1.1.1.0" \
    "snmpget (system description)"

test_snmp_output \
    "snmpget -v2c -c public localhost 1.3.6.1.2.1.1.5.0" \
    "snmpget (system name)"

test_snmp_output \
    "snmpget -v2c -c public localhost 1.3.6.1.2.1.1.3.0" \
    "snmpget (uptime)"

echo ""

# Test snmpwalk
echo -e "${YELLOW}=== SNMP Walk Tests ===${NC}"
test_snmp_command \
    "snmpwalk -v2c -c public localhost 1.3.6.1.2.1.1 | head -5" \
    "snmpwalk (system MIB)"

test_snmp_command \
    "snmpwalk -v2c -c public localhost 1.3.6.1.2.1.25.4.2.1.2 | head -5" \
    "snmpwalk (process table)"

echo ""

# Test snmptranslate
echo -e "${YELLOW}=== SNMP Translate Tests ===${NC}"
test_snmp_output \
    "snmptranslate -On 1.3.6.1.2.1.1.1.0" \
    "snmptranslate (OID to name)"

test_snmp_output \
    "snmptranslate -Of 1.3.6.1.2.1.1.1.0" \
    "snmptranslate (full OID)"

echo ""

# Test specific MIBs
echo -e "${YELLOW}=== MIB Tests ===${NC}"
test_snmp_command \
    "snmpget -v2c -c public localhost 1.3.6.1.2.1.25.1.1.0" \
    "System uptime"

test_snmp_command \
    "snmpget -v2c -c public localhost 1.3.6.1.2.1.1.4.0" \
    "System contact"

test_snmp_command \
    "snmpget -v2c -c public localhost 1.3.6.1.2.1.1.6.0" \
    "System location"

echo ""

# Test process monitoring (if configured)
echo -e "${YELLOW}=== Process Monitoring Tests ===${NC}"
test_snmp_command \
    "snmpwalk -v2c -c public localhost 1.3.6.1.2.1.25.4.2.1.2 | grep -i mongod" \
    "MongoDB process monitoring" || echo -e "${YELLOW}⚠ Process monitoring may not be configured${NC}"

echo ""

# Display SNMP system information
echo -e "${YELLOW}=== SNMP System Information ===${NC}"
echo -e "${BLUE}System Description:${NC}"
snmpget -v2c -c public localhost 1.3.6.1.2.1.1.1.0 2>/dev/null | head -1 || echo -e "${RED}Failed to retrieve${NC}"

echo -e "${BLUE}System Name:${NC}"
snmpget -v2c -c public localhost 1.3.6.1.2.1.1.5.0 2>/dev/null | head -1 || echo -e "${RED}Failed to retrieve${NC}"

echo -e "${BLUE}System Uptime:${NC}"
snmpget -v2c -c public localhost 1.3.6.1.2.1.1.3.0 2>/dev/null | head -1 || echo -e "${RED}Failed to retrieve${NC}"

echo ""

# Summary
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Test Summary${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Passed: $PASSED${NC}"
echo -e "${RED}Failed: $FAILED${NC}"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}✓ All SNMP tests passed!${NC}"
    echo ""
    echo -e "${YELLOW}Try these commands:${NC}"
    echo -e "  snmpwalk -v2c -c public localhost 1.3.6.1.2.1.1"
    echo -e "  snmpget -v2c -c public localhost 1.3.6.1.2.1.1.1.0"
    echo -e "  snmptranslate -On 1.3.6.1.2.1.1.1.0"
    exit 0
else
    echo -e "${YELLOW}⚠ Some tests failed. Check service status and logs.${NC}"
    echo -e "${YELLOW}View logs: sudo journalctl -u snmpd -n 50${NC}"
    echo -e "${YELLOW}Test manually: snmpget -v2c -c public localhost 1.3.6.1.2.1.1.1.0${NC}"
    exit 1
fi

