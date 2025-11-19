# Step-by-Step Deployment Guide for Ubuntu VMware

This guide provides detailed instructions for deploying the 5G Core Management Prototype on Ubuntu 22.04 LTS in VMware.

## 📋 Prerequisites

### VMware Setup
- VMware Workstation Pro/Player or VMware Fusion installed
- At least 8GB RAM available on host machine
- 20GB+ free disk space

### Ubuntu VM Requirements
- **OS**: Ubuntu 22.04 LTS (Jammy Jellyfish)
- **RAM**: Minimum 4GB (8GB recommended)
- **Disk**: 20GB minimum (40GB recommended)
- **CPU**: 2 cores minimum (4 cores recommended)
- **Network**: NAT or Bridged adapter

## 🚀 Step 1: Create Ubuntu VM in VMware

### 1.1 Create New Virtual Machine
1. Open VMware Workstation
2. Click **File** → **New Virtual Machine**
3. Select **Typical** configuration
4. Choose **Installer disc image file (iso)**
5. Browse and select Ubuntu 22.04 LTS ISO file
6. Click **Next**

### 1.2 Configure VM Settings
1. **Full name**: `5G-Core-Management`
2. **User name**: `open5gs` (or your preferred username)
3. **Password**: Choose a strong password
4. **Confirm password**: Re-enter password
5. Click **Next**

### 1.3 Set VM Resources
1. **Location**: Choose a location with 40GB+ free space
2. **Disk size**: Set to **40GB** (minimum 20GB)
3. **Split virtual disk**: Choose based on your preference
4. Click **Next**

### 1.4 Customize Hardware (Important!)
1. Click **Customize Hardware** before finishing
2. **Memory**: Set to **8192 MB** (8GB) - minimum 4096 MB
3. **Processors**: Set to **2** cores (minimum) or **4** cores (recommended)
4. **Network Adapter**: 
   - Select **NAT** (for internet access)
   - Or **Bridged** (if you need direct network access)
5. Click **Close**
6. Click **Finish**

### 1.5 Install Ubuntu
1. Power on the VM
2. Follow Ubuntu installation wizard:
   - Select **Normal installation**
   - Check **Install third-party software**
   - Choose **Erase disk and install Ubuntu**
   - Set timezone and keyboard layout
   - Wait for installation to complete (15-30 minutes)
3. Restart when prompted

## 🔧 Step 2: Initial Ubuntu Configuration

### 2.1 Update System
After first login, open Terminal (Ctrl+Alt+T) and run:

```bash
# Update package list
sudo apt update

# Upgrade system
sudo apt upgrade -y

# Install essential tools
sudo apt install -y git wget curl vim net-tools
```

### 2.2 Configure Network (if needed)
```bash
# Check network connectivity
ping -c 3 8.8.8.8

# Check IP address
ip addr show

# If using static IP (optional):
# sudo nano /etc/netplan/00-installer-config.yaml
# sudo netplan apply
```

### 2.3 Enable SSH (Optional but Recommended)
```bash
# Install SSH server
sudo apt install -y openssh-server

# Enable and start SSH
sudo systemctl enable ssh
sudo systemctl start ssh

# Check SSH status
sudo systemctl status ssh

# Note your IP address for SSH access
hostname -I
```

## 📥 Step 3: Transfer Project to VM

### Option A: Using Git (Recommended)
```bash
# Install git if not already installed
sudo apt install -y git

# Clone or download the project
cd ~
git clone <your-repo-url> 5g-core-management-prototype
# OR download and extract the project folder
```

### Option B: Using SCP (from Host Machine)
From your Windows host machine (PowerShell):
```powershell
# Navigate to project directory
cd "C:\Users\Appu Raj\Desktop\nms3"

# Copy project to VM (replace IP and username)
scp -r 5g-core-management-prototype open5gs@<VM-IP>:/home/open5gs/
```

### Option C: Using Shared Folders (VMware)
1. In VMware: **VM** → **Settings** → **Options** → **Shared Folders**
2. Enable **Always enabled**
3. Add folder: Browse to your project directory
4. In Ubuntu VM:
```bash
# Access shared folder
cd /mnt/hgfs/<shared-folder-name>
# Copy project to home directory
cp -r 5g-core-management-prototype ~/
```

### Option D: Using USB Drive
1. Insert USB drive in host
2. In VMware: **VM** → **Removable Devices** → **USB** → **Connect**
3. In Ubuntu:
```bash
# Mount USB (usually auto-mounted)
# Copy project
cp -r /media/<username>/<usb-name>/5g-core-management-prototype ~/
```

## 🗂️ Step 4: Navigate to Project Directory

```bash
# Navigate to project
cd ~/5g-core-management-prototype

# Verify files are present
ls -la

# Check structure
tree -L 2  # or: find . -type f -name "*.sh" | head -10
```

## 🔐 Step 5: Make Scripts Executable

```bash
# Make all scripts executable
chmod +x scripts/*.sh
chmod +x tests/*.sh

# Verify permissions
ls -l scripts/
ls -l tests/
```

## 📦 Step 6: Install MongoDB

```bash
# Run MongoDB installation script
sudo bash scripts/install_mongodb.sh

# Wait for installation (5-10 minutes)
# Script will:
# - Install MongoDB 7.0
# - Create admin user
# - Create open5gs database user
# - Start MongoDB service

# Verify MongoDB is running
sudo systemctl status mongod

# Test MongoDB connection
mongosh --eval "db.adminCommand('ping')"
```

**Expected Output**: `{ ok: 1 }`

## 📡 Step 7: Install Open5GS

```bash
# Run Open5GS installation script
sudo bash scripts/install_open5gs.sh

# This will take 15-30 minutes as it:
# - Installs build dependencies
# - Clones Open5GS repository
# - Builds from source
# - Creates systemd services

# Verify installation
which open5gs-amfd
which open5gs-smfd
which open5gs-upfd
```

**Note**: If build fails, check logs and ensure you have enough disk space (20GB+ free).

## ⚙️ Step 8: Configure Open5GS

```bash
# Run configuration script
sudo bash scripts/configure_open5gs.sh

# This will:
# - Detect your VM's IP address
# - Configure AMF, SMF, UPF, UDM, AUSF, PCF
# - Set PLMN (MCC: 001, MNC: 01)
# - Create configuration files

# Verify configuration files exist
ls -la /etc/open5gs/
```

## 🌐 Step 9: Install WebUI (Optional but Recommended)

```bash
# Run WebUI installation script
sudo bash scripts/install_webui.sh

# This will:
# - Install Node.js 18.x
# - Clone Open5GS WebUI
# - Install npm dependencies
# - Start WebUI service

# Wait for installation (5-10 minutes)

# Get VM IP address
hostname -I

# Test WebUI (replace with your VM IP)
curl http://localhost:3000
```

**Access WebUI**: `http://<VM-IP>:3000` (default: admin/admin)

## 🔌 Step 10: Install Netopeer2 (Optional)

```bash
# Run Netopeer2 installation script
sudo bash scripts/install_netopeer2.sh

# This will take 20-40 minutes as it:
# - Builds libyang, sysrepo, libnetconf2
# - Builds netopeer2-server
# - Installs YANG models
# - Starts NETCONF server

# Verify installation
sudo systemctl status netopeer2-server
```

## 📊 Step 11: Install SNMP (Optional)

```bash
# Run SNMP installation script
sudo bash scripts/install_snmp.sh

# This will:
# - Install SNMP packages
# - Configure SNMP daemon
# - Start SNMP service

# Test SNMP
snmpget -v2c -c public localhost 1.3.6.1.2.1.1.1.0
```

## ✅ Step 12: Start All Services

```bash
# Start MongoDB (if not already running)
sudo systemctl start mongod
sudo systemctl enable mongod

# Start Open5GS services in order
sudo systemctl start open5gs-udmd
sudo systemctl start open5gs-ausfd
sudo systemctl start open5gs-pcfd
sudo systemctl start open5gs-amfd
sudo systemctl start open5gs-smfd
sudo systemctl start open5gs-upfd

# Enable services to start on boot
sudo systemctl enable open5gs-udmd
sudo systemctl enable open5gs-ausfd
sudo systemctl enable open5gs-pcfd
sudo systemctl enable open5gs-amfd
sudo systemctl enable open5gs-smfd
sudo systemctl enable open5gs-upfd

# Start WebUI (if installed)
sudo systemctl start open5gs-webui
sudo systemctl enable open5gs-webui

# Start Netopeer2 (if installed)
sudo systemctl start netopeer2-server
sudo systemctl enable netopeer2-server

# Start SNMP (if installed)
sudo systemctl start snmpd
sudo systemctl enable snmpd
```

## 🧪 Step 13: Validate System

```bash
# Run comprehensive validation
sudo bash scripts/validate_system.sh

# This will test:
# - MongoDB connection
# - All Open5GS services
# - WebUI accessibility
# - NETCONF connection
# - SNMP queries
# - Network connectivity

# Expected: All checks should pass (or show warnings for optional components)
```

## 🧪 Step 14: Run Test Suites

```bash
# Test Open5GS
sudo bash tests/test_open5gs.sh

# Test NETCONF
sudo bash tests/test_netconf.sh

# Test SNMP
sudo bash tests/test_snmp.sh
```

## 🔍 Step 15: Verify Services

```bash
# Check all service statuses
sudo systemctl status mongod
sudo systemctl status open5gs-amfd
sudo systemctl status open5gs-smfd
sudo systemctl status open5gs-upfd
sudo systemctl status open5gs-webui
sudo systemctl status netopeer2-server
sudo systemctl status snmpd

# Check listening ports
sudo netstat -tulpn | grep -E '27017|38412|8080|2152|3000|830|161'

# View logs
sudo journalctl -u open5gs-amfd -n 20
sudo journalctl -u open5gs-smfd -n 20
```

## 🌐 Step 16: Access Services

### From VM (localhost)
- **WebUI**: http://localhost:3000
- **MongoDB**: mongodb://localhost:27017

### From Host Machine (VMware NAT)
1. Find VM IP address:
```bash
hostname -I
```

2. Access from host browser:
- **WebUI**: http://<VM-IP>:3000
- Example: http://192.168.1.100:3000

### From Host Machine (VMware Bridged)
- Use the VM's IP address directly
- Ensure firewall allows connections:
```bash
# In VM, allow ports through firewall
sudo ufw allow 3000/tcp  # WebUI
sudo ufw allow 830/tcp   # NETCONF
sudo ufw allow 161/udp   # SNMP
```

## 🔧 Step 17: Configure Firewall (if needed)

```bash
# Check firewall status
sudo ufw status

# If firewall is active, allow required ports
sudo ufw allow 27017/tcp  # MongoDB
sudo ufw allow 38412/sctp  # AMF
sudo ufw allow 8080/tcp    # SMF
sudo ufw allow 2152/udp    # UPF
sudo ufw allow 3000/tcp   # WebUI
sudo ufw allow 830/tcp     # NETCONF
sudo ufw allow 161/udp     # SNMP
```

## 📝 Step 18: Initial Configuration

### Access WebUI
1. Open browser: http://<VM-IP>:3000
2. Login with: `admin` / `admin`
3. **Change password immediately!**
4. Navigate to **Subscribers** to add test subscribers

### Test NETCONF
```bash
# Connect to NETCONF server
netopeer2-cli -h localhost -p 830 -u root

# Try sample RPC
user-rpc configs/sample_netconf_rpc.xml

# Exit
quit
```

### Test SNMP
```bash
# Get system info
snmpget -v2c -c public localhost 1.3.6.1.2.1.1.1.0

# Walk system MIB
snmpwalk -v2c -c public localhost 1.3.6.1.2.1.1
```

## 🐛 Troubleshooting

### Issue: Services won't start
```bash
# Check service status
sudo systemctl status <service-name>

# View detailed logs
sudo journalctl -u <service-name> -n 50

# Check configuration
sudo <service-binary> --check-config
```

### Issue: Build failures
```bash
# Check disk space
df -h

# Check memory
free -h

# Install missing dependencies
sudo apt install -f
```

### Issue: Network connectivity
```bash
# Test internet
ping -c 3 8.8.8.8

# Check DNS
nslookup google.com

# Restart network
sudo systemctl restart networking
```

### Issue: Port conflicts
```bash
# Check what's using a port
sudo netstat -tulpn | grep <port>

# Kill process if needed
sudo kill -9 <PID>
```

## 📊 Verification Checklist

- [ ] MongoDB is running and accessible
- [ ] All Open5GS services are active
- [ ] WebUI is accessible from browser
- [ ] NETCONF server accepts connections
- [ ] SNMP responds to queries
- [ ] Validation script passes all tests
- [ ] Test scripts pass
- [ ] Services start on boot

## 🎉 Deployment Complete!

Your 5G Core Management system is now deployed and ready to use!

### Next Steps:
1. Add subscribers via WebUI
2. Configure network interfaces
3. Test NETCONF operations
4. Set up SNMP monitoring
5. Review architecture diagram
6. Explore YANG models

### Useful Commands:
```bash
# View all service status
sudo systemctl status mongod open5gs-amfd open5gs-smfd open5gs-upfd

# Restart all services
sudo systemctl restart mongod open5gs-amfd open5gs-smfd open5gs-upfd

# View logs
sudo journalctl -u open5gs-amfd -f

# Validate system
sudo bash scripts/validate_system.sh
```

---

**Deployment Time**: Approximately 1-2 hours (depending on internet speed and VM resources)

**Support**: Refer to README.md for detailed documentation and troubleshooting

