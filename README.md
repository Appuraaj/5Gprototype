# 5G Core Management Prototype

A complete working prototype for installing, configuring, and managing a 5G Core network using Open5GS, MongoDB, NETCONF/YANG, SNMP monitoring, and WebUI.

## 📋 Table of Contents

- [Project Overview](#project-overview)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Installation Guide](#installation-guide)
- [Configuration](#configuration)
- [Usage](#usage)
- [Validation](#validation)
- [Troubleshooting](#troubleshooting)
- [Future Enhancements](#future-enhancements)

## 🎯 Project Overview

This project provides a complete 5G Core network management solution with:

- **Open5GS 5G Core**: Complete 5G Core Network Functions (AMF, SMF, UPF, etc.)
- **MongoDB**: Backend database for subscriber and network data
- **WebUI**: Web-based subscriber management interface
- **NETCONF Server (Netopeer2)**: Network configuration protocol server
- **YANG Models**: Data modeling for network configuration
- **SNMP Monitoring**: Network monitoring and metrics collection
- **Validation Tests**: Automated system validation scripts

## 🏗️ Architecture

See the detailed architecture diagram in [architecture/diagram.mmd](architecture/diagram.mmd).

### Component Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    Ubuntu 22.04 VM                          │
│                                                             │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐     │
│  │   Open5GS    │  │   MongoDB    │  │    WebUI     │     │
│  │   (AMF/SMF/  │  │   Database   │  │  Subscriber  │     │
│  │    UPF/etc)  │◄─┤              │◄─┤  Management  │     │
│  └──────────────┘  └──────────────┘  └──────────────┘     │
│         │                                                  │
│         ▼                                                  │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐     │
│  │  Netopeer2   │  │  YANG Models │  │  SNMP Agent  │     │
│  │  NETCONF     │◄─┤  (Config)    │  │  (Monitoring)│     │
│  │   Server     │  │              │  │              │     │
│  └──────────────┘  └──────────────┘  └──────────────┘     │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

### Key Components

1. **Open5GS Core Network Functions**
   - AMF (Access and Mobility Management Function)
   - SMF (Session Management Function)
   - UPF (User Plane Function)
   - UDM (Unified Data Management)
   - AUSF (Authentication Server Function)
   - PCF (Policy Control Function)

2. **MongoDB**
   - Stores subscriber profiles
   - Network configuration data
   - Session information

3. **WebUI**
   - Subscriber management interface
   - Real-time network status
   - Configuration management

4. **NETCONF/YANG**
   - Standardized network configuration
   - YANG data models for 5G Core
   - Programmatic network management

5. **SNMP**
   - Network monitoring
   - Performance metrics
   - Health checks

## 📦 Prerequisites

- **Operating System**: Ubuntu 22.04 LTS (tested on VMware)
- **RAM**: Minimum 4GB (8GB recommended)
- **Disk Space**: Minimum 20GB free space
- **Network**: Internet connection for package installation
- **User**: sudo/root access required

### Required Packages (Auto-installed by scripts)
- build-essential
- git
- cmake
- libssl-dev
- libmongoc-dev
- libyaml-dev
- net-snmp
- net-snmp-utils

## 🚀 Quick Start

### 1. Clone and Navigate

```bash
cd 5g-core-management-prototype
```

### 2. Run Installation Scripts

Execute scripts in order:

```bash
# Install MongoDB
sudo bash scripts/install_mongodb.sh

# Install Open5GS
sudo bash scripts/install_open5gs.sh

# Configure Open5GS
sudo bash scripts/configure_open5gs.sh

# Install WebUI
sudo bash scripts/install_webui.sh

# Install Netopeer2
sudo bash scripts/install_netopeer2.sh

# Install SNMP
sudo bash scripts/install_snmp.sh
```

### 3. Validate System

```bash
sudo bash scripts/validate_system.sh
```

### 4. Run Tests

```bash
# Test Open5GS
sudo bash tests/test_open5gs.sh

# Test NETCONF
sudo bash tests/test_netconf.sh

# Test SNMP
sudo bash tests/test_snmp.sh
```

## 📖 Installation Guide

### Step-by-Step Installation

#### 1. MongoDB Installation

MongoDB stores all subscriber and network configuration data.

```bash
sudo bash scripts/install_mongodb.sh
```

**What it does:**
- Installs MongoDB 7.0
- Creates systemd service
- Configures authentication
- Creates admin user
- Starts MongoDB service

**Verify:**
```bash
sudo systemctl status mongod
mongosh --eval "db.adminCommand('ping')"
```

#### 2. Open5GS Installation

Open5GS provides the 5G Core network functions.

```bash
sudo bash scripts/install_open5gs.sh
```

**What it does:**
- Installs dependencies (libmongoc, libyaml, etc.)
- Clones Open5GS from GitHub
- Builds and installs all components
- Creates systemd services for AMF, SMF, UPF, etc.

**Components installed:**
- `open5gs-amfd` - AMF daemon
- `open5gs-smfd` - SMF daemon
- `open5gs-upfd` - UPF daemon
- `open5gs-udmd` - UDM daemon
- `open5gs-ausfd` - AUSF daemon
- `open5gs-pcfd` - PCF daemon

**Verify:**
```bash
sudo systemctl status open5gs-amfd
sudo systemctl status open5gs-smfd
```

#### 3. Open5GS Configuration

Configures Open5GS with proper network settings.

```bash
sudo bash scripts/configure_open5gs.sh
```

**What it does:**
- Configures AMF, SMF, UPF, UDM, AUSF, PCF
- Sets up TAI (Tracking Area Identity)
- Configures PLMN (Public Land Mobile Network)
- Sets up GTP-U tunnel interfaces
- Creates initial subscriber database entries

#### 4. WebUI Installation

Web-based interface for subscriber management.

```bash
sudo bash scripts/install_webui.sh
```

**What it does:**
- Installs Node.js and npm
- Clones Open5GS WebUI
- Installs dependencies
- Configures and starts WebUI service
- Sets up nginx reverse proxy (optional)

**Access:**
- URL: `http://localhost:3000` or `http://<VM-IP>:3000`
- Default credentials: admin/admin (change on first login)

#### 5. Netopeer2 Installation

NETCONF server for network configuration management.

```bash
sudo bash scripts/install_netopeer2.sh
```

**What it does:**
- Installs dependencies (libyang, libnetconf2, sysrepo)
- Builds and installs Netopeer2
- Configures NETCONF server
- Sets up YANG model repository
- Starts netopeer2-server service

**Verify:**
```bash
sudo systemctl status netopeer2-server
netopeer2-cli -h localhost -p 830
```

#### 6. SNMP Installation

SNMP agent for network monitoring.

```bash
sudo bash scripts/install_snmp.sh
```

**What it does:**
- Installs net-snmp and utilities
- Configures SNMP daemon
- Sets up community strings
- Configures access control
- Starts snmpd service

**Verify:**
```bash
sudo systemctl status snmpd
snmpwalk -v2c -c public localhost
```

## ⚙️ Configuration

### Open5GS Configuration Files

Configuration files are located in `/etc/open5gs/`:

- `amf.yaml` - AMF configuration
- `smf.yaml` - SMF configuration
- `upf.yaml` - UPF configuration
- `udm.yaml` - UDM configuration
- `ausf.yaml` - AUSF configuration
- `pcf.yaml` - PCF configuration

### MongoDB Configuration

- Config file: `/etc/mongod.conf`
- Data directory: `/var/lib/mongodb`
- Log directory: `/var/log/mongodb`

### NETCONF Configuration

- Server config: `/etc/netopeer2-server.conf`
- YANG models: `/usr/local/share/yang/modules/`
- Sysrepo datastore: `/etc/sysrepo/`

### SNMP Configuration

- Config file: `configs/snmpd.conf` (copy to `/etc/snmp/snmpd.conf`)
- Community: `public` (change in production)
- Port: 161 (UDP)

## 🔧 Usage

### Managing Subscribers via WebUI

1. Access WebUI: `http://<VM-IP>:3000`
2. Login with admin credentials
3. Navigate to "Subscribers"
4. Add/Edit/Delete subscribers
5. Configure IMSI, MSISDN, APN, etc.

### Using NETCONF

#### Connect to Netopeer2 Server

```bash
netopeer2-cli -h localhost -p 830
```

#### Load YANG Model

```bash
netopeer2-cli -h localhost -p 830
> connect
> user-rpc configs/sample_netconf_rpc.xml
```

#### Example RPC (from sample_netconf_rpc.xml)

```xml
<rpc xmlns="urn:ietf:params:xml:ns:netconf:base:1.0">
  <get-config>
    <source>
      <running/>
    </source>
  </get-config>
</rpc>
```

#### Load Custom YANG Model

```bash
sysrepoctl -i configs/yang/demo.yang
```

### SNMP Monitoring

#### Basic SNMP Queries

```bash
# Get system description
snmpget -v2c -c public localhost 1.3.6.1.2.1.1.1.0

# Walk system MIB
snmpwalk -v2c -c public localhost 1.3.6.1.2.1.1

# Get interface statistics
snmpwalk -v2c -c public localhost 1.3.6.1.2.1.2.2

# Translate OID
snmptranslate -On 1.3.6.1.2.1.1.1.0
```

#### Monitor Open5GS Services

```bash
# Check if AMF is running
snmpget -v2c -c public localhost 1.3.6.1.2.1.25.4.2.1.2.$(pgrep -f open5gs-amfd)
```

### Managing Services

```bash
# Start all Open5GS services
sudo systemctl start open5gs-amfd open5gs-smfd open5gs-upfd

# Stop services
sudo systemctl stop open5gs-amfd open5gs-smfd open5gs-upfd

# Restart services
sudo systemctl restart open5gs-amfd

# Check status
sudo systemctl status open5gs-amfd

# View logs
sudo journalctl -u open5gs-amfd -f
```

## ✅ Validation

### Automated Validation

Run the comprehensive validation script:

```bash
sudo bash scripts/validate_system.sh
```

**What it checks:**
- ✅ MongoDB service running
- ✅ MongoDB connection
- ✅ AMF service running
- ✅ SMF service running
- ✅ UPF service running
- ✅ Netopeer2 service running
- ✅ SNMP daemon running
- ✅ SNMP responding to queries
- ✅ YANG modules loaded
- ✅ NETCONF connection possible
- ✅ WebUI accessible (if installed)

### Manual Validation Checklist

- [ ] MongoDB is running and accessible
- [ ] All Open5GS services are active
- [ ] WebUI is accessible
- [ ] NETCONF server accepts connections
- [ ] YANG models are loaded
- [ ] SNMP responds to queries
- [ ] Network interfaces are configured
- [ ] Firewall allows required ports

### Port Requirements

| Service | Port | Protocol |
|---------|------|----------|
| MongoDB | 27017 | TCP |
| AMF | 38412 | SCTP |
| SMF | 8080 | HTTP |
| UPF | 2152 | UDP (GTP-U) |
| WebUI | 3000 | HTTP |
| NETCONF | 830 | SSH |
| SNMP | 161 | UDP |

## 🔍 Troubleshooting

### MongoDB Issues

**Problem**: MongoDB won't start

```bash
# Check logs
sudo journalctl -u mongod -n 50

# Check permissions
sudo chown -R mongodb:mongodb /var/lib/mongodb
sudo chown -R mongodb:mongodb /var/log/mongodb

# Restart service
sudo systemctl restart mongod
```

**Problem**: Cannot connect to MongoDB

```bash
# Check if service is running
sudo systemctl status mongod

# Test connection
mongosh --eval "db.adminCommand('ping')"

# Check firewall
sudo ufw status
sudo ufw allow 27017/tcp
```

### Open5GS Issues

**Problem**: AMF/SMF/UPF won't start

```bash
# Check service status
sudo systemctl status open5gs-amfd

# View detailed logs
sudo journalctl -u open5gs-amfd -n 100

# Check configuration
sudo open5gs-amfd --check-config

# Verify MongoDB connection
mongosh open5gs --eval "db.subscribers.find()"
```

**Problem**: Services crash on startup

```bash
# Check system resources
free -h
df -h

# Check for port conflicts
sudo netstat -tulpn | grep -E '38412|8080|2152'

# Verify dependencies
ldd /usr/local/bin/open5gs-amfd
```

### NETCONF Issues

**Problem**: Cannot connect to Netopeer2

```bash
# Check service status
sudo systemctl status netopeer2-server

# Check SSH keys
ls -la /etc/netopeer2-server/ssh_host_*

# Regenerate SSH keys
sudo netopeer2-server -k

# Test connection
netopeer2-cli -h localhost -p 830 -u root
```

**Problem**: YANG models not loading

```bash
# List loaded models
sysrepoctl -l

# Install model manually
sysrepoctl -i configs/yang/demo.yang

# Check model syntax
yanglint configs/yang/demo.yang
```

### SNMP Issues

**Problem**: SNMP not responding

```bash
# Check service status
sudo systemctl status snmpd

# Verify configuration
sudo snmpd -f -Le -d

# Test locally
snmpget -v2c -c public localhost 1.3.6.1.2.1.1.1.0

# Check firewall
sudo ufw allow 161/udp
```

### WebUI Issues

**Problem**: WebUI not accessible

```bash
# Check service status
sudo systemctl status open5gs-webui

# Check if port is listening
sudo netstat -tulpn | grep 3000

# View logs
sudo journalctl -u open5gs-webui -n 50

# Restart service
sudo systemctl restart open5gs-webui
```

### General Issues

**Problem**: Services fail after reboot

```bash
# Enable services to start on boot
sudo systemctl enable mongod
sudo systemctl enable open5gs-amfd
sudo systemctl enable open5gs-smfd
sudo systemctl enable open5gs-upfd
sudo systemctl enable netopeer2-server
sudo systemctl enable snmpd
```

**Problem**: Permission denied errors

```bash
# Check file permissions
ls -la /etc/open5gs/
ls -la /var/lib/mongodb/

# Fix ownership if needed
sudo chown -R open5gs:open5gs /etc/open5gs/
```

## 🚀 Future Enhancements

### Planned Features

1. **RESTCONF Integration**
   - REST API for NETCONF operations
   - HTTP/HTTPS access to YANG models
   - JSON encoding support

2. **Automation Scripts**
   - Automated subscriber provisioning
   - Bulk configuration management
   - Health monitoring and auto-recovery

3. **Advanced Monitoring**
   - Prometheus integration
   - Grafana dashboards
   - Real-time metrics collection

4. **Security Enhancements**
   - TLS/SSL for all services
   - Certificate management
   - Role-based access control (RBAC)

5. **Containerization**
   - Docker Compose setup
   - Kubernetes manifests
   - Container orchestration

6. **CI/CD Integration**
   - Automated testing pipeline
   - Configuration validation
   - Deployment automation

## 📚 Additional Resources

- [Open5GS Documentation](https://open5gs.org/)
- [MongoDB Documentation](https://docs.mongodb.com/)
- [NETCONF RFC 6241](https://tools.ietf.org/html/rfc6241)
- [YANG RFC 6020](https://tools.ietf.org/html/rfc6020)
- [SNMP Documentation](http://www.net-snmp.org/docs/)

## 📝 License

This project is provided as-is for educational and prototyping purposes.

## 🤝 Contributing

Contributions are welcome! Please ensure all scripts are tested on Ubuntu 22.04 before submitting.

## 📧 Support

For issues and questions:
1. Check the Troubleshooting section
2. Review service logs
3. Validate system configuration
4. Check network connectivity

---

**Last Updated**: 2025
**Tested On**: Ubuntu 22.04 LTS (VMware)
**Status**: Production Ready

