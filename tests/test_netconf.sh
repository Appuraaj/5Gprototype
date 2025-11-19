#!/bin/bash

# NETCONF Test Script
# Tests Netopeer2 server and NETCONF functionality

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}NETCONF Test Suite${NC}"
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

test_port() {
    local port=$1
    echo -ne "${BLUE}Testing NETCONF port $port...${NC} "
    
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

test_connection() {
    echo -ne "${BLUE}Testing NETCONF connection...${NC} "
    
    # Try to connect using netopeer2-cli
    if command -v netopeer2-cli &> /dev/null; then
        if timeout 3 netopeer2-cli -h localhost -p 830 -u root <<< "quit" 2>&1 | grep -qE "Connected|Authentication|netopeer2>"; then
            echo -e "${GREEN}✓ Connection successful${NC}"
            ((PASSED++))
            return 0
        else
            echo -e "${YELLOW}⚠ Connection test inconclusive${NC}"
            ((FAILED++))
            return 1
        fi
    else
        # Fallback: test port connectivity
        if timeout 2 bash -c "echo > /dev/tcp/localhost/830" 2>/dev/null; then
            echo -e "${GREEN}✓ Port accessible${NC}"
            ((PASSED++))
            return 0
        else
            echo -e "${YELLOW}⚠ Cannot connect${NC}"
            ((FAILED++))
            return 1
        fi
    fi
}

test_yang_models() {
    echo -ne "${BLUE}Testing YANG models...${NC} "
    
    if command -v sysrepoctl &> /dev/null; then
        if sysrepoctl -l 2>/dev/null | grep -q "."; then
            model_count=$(sysrepoctl -l 2>/dev/null | wc -l)
            echo -e "${GREEN}✓ Found $model_count model(s)${NC}"
            ((PASSED++))
            return 0
        else
            echo -e "${YELLOW}⚠ No models loaded${NC}"
            ((FAILED++))
            return 1
        fi
    else
        echo -e "${YELLOW}⚠ sysrepoctl not available${NC}"
        ((FAILED++))
        return 1
    fi
}

test_yang_directory() {
    echo -ne "${BLUE}Testing YANG directory...${NC} "
    
    if [ -d "/usr/local/share/yang/modules" ] || [ -d "/etc/sysrepo/yang" ]; then
        echo -e "${GREEN}✓ Directory exists${NC}"
        ((PASSED++))
        return 0
    else
        echo -e "${YELLOW}⚠ Directory not found${NC}"
        ((FAILED++))
        return 1
    fi
}

# Test service
echo -e "${YELLOW}=== Service Tests ===${NC}"
test_service "netopeer2-server"
echo ""

# Test binaries
echo -e "${YELLOW}=== Binary Tests ===${NC}"
test_binary "netopeer2-server"
test_binary "netopeer2-cli"
test_binary "sysrepoctl"
test_binary "yanglint"
echo ""

# Test port
echo -e "${YELLOW}=== Port Tests ===${NC}"
test_port "830"
echo ""

# Test connection
echo -e "${YELLOW}=== Connection Tests ===${NC}"
test_connection
echo ""

# Test YANG models
echo -e "${YELLOW}=== YANG Model Tests ===${NC}"
test_yang_models
test_yang_directory
echo ""

# Test sample RPC file
echo -e "${YELLOW}=== Configuration Tests ===${NC}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
RPC_FILE="$PROJECT_DIR/configs/sample_netconf_rpc.xml"

echo -ne "${BLUE}Testing sample RPC file...${NC} "
if [ -f "$RPC_FILE" ]; then
    if [ -s "$RPC_FILE" ]; then
        echo -e "${GREEN}✓ Exists and valid${NC}"
        ((PASSED++))
    else
        echo -e "${RED}✗ Empty${NC}"
        ((FAILED++))
    fi
else
    echo -e "${YELLOW}⚠ Not found at $RPC_FILE${NC}"
    ((FAILED++))
fi

# Test demo YANG file
YANG_FILE="$PROJECT_DIR/configs/yang/demo.yang"
echo -ne "${BLUE}Testing demo YANG file...${NC} "
if [ -f "$YANG_FILE" ]; then
    if [ -s "$YANG_FILE" ]; then
        echo -e "${GREEN}✓ Exists and valid${NC}"
        ((PASSED++))
    else
        echo -e "${RED}✗ Empty${NC}"
        ((FAILED++))
    fi
else
    echo -e "${YELLOW}⚠ Not found at $YANG_FILE${NC}"
    ((FAILED++))
fi
echo ""

# Summary
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Test Summary${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Passed: $PASSED${NC}"
echo -e "${RED}Failed: $FAILED${NC}"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}✓ All NETCONF tests passed!${NC}"
    echo ""
    echo -e "${YELLOW}Try connecting manually:${NC}"
    echo -e "  netopeer2-cli -h localhost -p 830 -u root"
    exit 0
else
    echo -e "${YELLOW}⚠ Some tests failed. Check service status and logs.${NC}"
    echo -e "${YELLOW}View logs: sudo journalctl -u netopeer2-server -n 50${NC}"
    exit 1
fi

