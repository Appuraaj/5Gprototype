# Quick Start Guide

## Prerequisites

- Ubuntu 22.04 LTS (VMware or physical)
- Minimum 4GB RAM (8GB recommended)
- 20GB free disk space
- Internet connection
- sudo/root access

## Installation Order

Execute scripts in this exact order:

```bash
# 1. Install MongoDB
sudo bash scripts/install_mongodb.sh

# 2. Install Open5GS
sudo bash scripts/install_open5gs.sh

# 3. Configure Open5GS
sudo bash scripts/configure_open5gs.sh

# 4. Install WebUI (optional)
sudo bash scripts/install_webui.sh

# 5. Install Netopeer2 (optional)
sudo bash scripts/install_netopeer2.sh

# 6. Install SNMP (optional)
sudo bash scripts/install_snmp.sh
```

## Validation

After installation, validate the system:

```bash
sudo bash scripts/validate_system.sh
```

## Start Services

```bash
# Start MongoDB (if not already running)
sudo systemctl start mongod

# Start Open5GS services
sudo systemctl start open5gs-udmd
sudo systemctl start open5gs-ausfd
sudo systemctl start open5gs-pcfd
sudo systemctl start open5gs-amfd
sudo systemctl start open5gs-smfd
sudo systemctl start open5gs-upfd

# Start WebUI (if installed)
sudo systemctl start open5gs-webui

# Start Netopeer2 (if installed)
sudo systemctl start netopeer2-server

# Start SNMP (if installed)
sudo systemctl start snmpd
```

## Check Status

```bash
# Check all services
sudo systemctl status mongod
sudo systemctl status open5gs-amfd
sudo systemctl status open5gs-smfd
sudo systemctl status open5gs-upfd
```

## Run Tests

```bash
# Test Open5GS
sudo bash tests/test_open5gs.sh

# Test NETCONF
sudo bash tests/test_netconf.sh

# Test SNMP
sudo bash tests/test_snmp.sh
```

## Access Points

- **WebUI**: http://localhost:3000 (admin/admin)
- **MongoDB**: mongodb://localhost:27017
- **NETCONF**: localhost:830
- **SNMP**: localhost:161

## Troubleshooting

If services fail to start:

1. Check logs: `sudo journalctl -u <service-name> -n 50`
2. Verify dependencies: `sudo bash scripts/validate_system.sh`
3. Check configuration: `/etc/open5gs/*.yaml`
4. Review README.md troubleshooting section

## Next Steps

1. Add subscribers via WebUI
2. Test NETCONF with sample RPCs
3. Monitor with SNMP
4. Configure network interfaces
5. Review architecture diagram

