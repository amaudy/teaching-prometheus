# Basic Installation: Prometheus and Node Exporter

This guide walks you through installing Prometheus and Node Exporter natively on Ubuntu 22.04 using systemd services.

## Overview

By the end of this section, you'll have:
- ✅ Prometheus running on port 9090
- ✅ Node Exporter running on port 9100  
- ✅ Both services managed by systemd
- ✅ Basic configuration files in place
- ✅ Services collecting and storing metrics

**Estimated time**: 15-20 minutes

## Prerequisites

Before starting:
- SSH connection to your Ubuntu 22.04 droplet
- Root or sudo access
- Internet connectivity for downloading packages

```bash
# Verify you're connected to your server
whoami  # Should show 'root'
lsb_release -a  # Should show Ubuntu 22.04
```

## Step 1: Create System Users and Directories

First, let's create dedicated users for security and organize our directories:

```bash
# Create system users (no login shells for security)
useradd --no-create-home --shell /usr/sbin/nologin prometheus || true
useradd --no-create-home --shell /usr/sbin/nologin node_exporter || true

# Create necessary directories
mkdir -p /etc/prometheus /var/lib/prometheus

# Set proper ownership
chown -R prometheus:prometheus /etc/prometheus /var/lib/prometheus
```

**What this does:**
- Creates dedicated users for each service (security best practice)
- Sets up directory structure for configuration and data
- Ensures proper file permissions

## Step 2: Install Prometheus

### Download Latest Version

Instead of hardcoding versions, let's get the latest automatically:

```bash
# Get latest Prometheus version from GitHub API
VER=$(curl -s https://api.github.com/repos/prometheus/prometheus/releases/latest | grep '"tag_name":' | sed -E 's/.*"v([^"]+)".*/\1/')
echo "Installing Prometheus version: $VER"

# Alternative: Set version manually if the API fails
# VER="2.53.1"
```

### Download and Install Binaries

```bash
# Work in /tmp to keep things clean
cd /tmp

# Download Prometheus
curl -LO https://github.com/prometheus/prometheus/releases/download/v${VER}/prometheus-${VER}.linux-amd64.tar.gz

# Verify download completed
ls -la prometheus-${VER}.linux-amd64.tar.gz

# Extract archive
tar -xzf prometheus-${VER}.linux-amd64.tar.gz
cd prometheus-${VER}.linux-amd64

# Install binaries to system location
cp prometheus promtool /usr/local/bin/
chown prometheus:prometheus /usr/local/bin/prometheus /usr/local/bin/promtool

# Install console libraries (for web UI)
cp -r consoles console_libraries /etc/prometheus/
cp prometheus.yml /etc/prometheus/prometheus.yml
chown -R prometheus:prometheus /etc/prometheus

# Cleanup downloaded files
cd /
rm -rf /tmp/prometheus-${VER}.linux-amd64*
```

### Verify Installation

```bash
# Check binaries are installed correctly
ls -la /usr/local/bin/prometheus /usr/local/bin/promtool

# Check config directory
ls -la /etc/prometheus/

# Test prometheus binary (should show version)
/usr/local/bin/prometheus --version
```

### Configure Prometheus

Create a basic configuration that will monitor itself and Node Exporter:

```bash
# Create basic prometheus configuration
cat > /etc/prometheus/prometheus.yml << 'EOF'
global:
  scrape_interval: 15s
  evaluation_interval: 15s

scrape_configs:
  - job_name: "prometheus"
    static_configs:
      - targets: ["localhost:9090"]
      
  - job_name: "node"
    static_configs:
      - targets: ["localhost:9100"]
EOF

# Ensure proper ownership
chown prometheus:prometheus /etc/prometheus/prometheus.yml
```

**Configuration explained:**
- `scrape_interval: 15s` - How often to collect metrics
- `prometheus` job - Monitors Prometheus itself
- `node` job - Will monitor Node Exporter (we'll install next)

## Step 3: Create Prometheus Service

Create a systemd service file to manage Prometheus:

```bash
cat > /etc/systemd/system/prometheus.service << 'EOF'
[Unit]
Description=Prometheus
Wants=network-online.target
After=network-online.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/prometheus \
  --config.file=/etc/prometheus/prometheus.yml \
  --storage.tsdb.path=/var/lib/prometheus \
  --web.console.libraries=/etc/prometheus/console_libraries \
  --web.console.templates=/etc/prometheus/consoles \
  --storage.tsdb.retention.time=200h \
  --web.enable-lifecycle
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF
```

**Service configuration explained:**
- Runs as `prometheus` user for security
- `--web.enable-lifecycle` allows configuration reloads
- `--storage.tsdb.retention.time=200h` keeps ~8 days of data
- `Restart=on-failure` ensures service stays running

## Step 4: Install Node Exporter

Node Exporter provides system metrics (CPU, memory, disk, network) to Prometheus.

### Download Latest Version

```bash
# Get latest Node Exporter version
NE_VER=$(curl -s https://api.github.com/repos/prometheus/node_exporter/releases/latest | grep '"tag_name":' | sed -E 's/.*"v([^"]+)".*/\1/')
echo "Installing Node Exporter version: $NE_VER"

# Alternative manual version if API fails
# NE_VER="1.8.2"
```

### Download and Install

```bash
# Work in /tmp
cd /tmp

# Download Node Exporter
curl -LO https://github.com/prometheus/node_exporter/releases/download/v${NE_VER}/node_exporter-${NE_VER}.linux-amd64.tar.gz

# Verify download
ls -la node_exporter-${NE_VER}.linux-amd64.tar.gz

# Extract and install
tar -xzf node_exporter-${NE_VER}.linux-amd64.tar.gz
cd node_exporter-${NE_VER}.linux-amd64
cp node_exporter /usr/local/bin/
chown node_exporter:node_exporter /usr/local/bin/node_exporter

# Cleanup
cd /
rm -rf /tmp/node_exporter-${NE_VER}.linux-amd64*
```

### Verify Installation

```bash
# Check binary is installed
ls -la /usr/local/bin/node_exporter

# Test node_exporter (should show version)
/usr/local/bin/node_exporter --version
```

### Create Node Exporter Service

```bash
cat > /etc/systemd/system/node_exporter.service << 'EOF'
[Unit]
Description=Node Exporter
Wants=network-online.target
After=network-online.target

[Service]
User=node_exporter
Group=node_exporter
Type=simple
ExecStart=/usr/local/bin/node_exporter
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF
```

**Node Exporter runs with minimal configuration:**
- No config file needed (uses sensible defaults)
- Exposes metrics on port 9100
- Collects system metrics automatically

## Step 5: Start and Enable Services

Now let's start both services:

```bash
# Reload systemd to pick up new service files
systemctl daemon-reload

# Enable services to start on boot
systemctl enable node_exporter prometheus

# Start services
systemctl start node_exporter prometheus

# Check status of both services
systemctl status prometheus node_exporter --no-pager
```

You should see both services as `active (running)`.

## Step 6: Verify Everything Works

### Check Ports are Listening

```bash
# Verify ports are open and services are listening
ss -tlnp | grep -E ':(9090|9100)\s'
```

Expected output:
```
LISTEN 0      128          0.0.0.0:9090      0.0.0.0:*    users:(("prometheus",pid=1234,fd=3))
LISTEN 0      128          0.0.0.0:9100      0.0.0.0:*    users:(("node_exporter",pid=5678,fd=3))
```

### Test Endpoints

```bash
# Test Prometheus (should return HTML)
curl http://localhost:9090/

# Test Node Exporter metrics (should show metrics)
curl http://localhost:9100/metrics | head -10
```

### Access Web Interface

From your browser, visit:
- **Prometheus**: `http://<your-droplet-ip>:9090`

Replace `<your-droplet-ip>` with your server's IP address.

You should see:
- Prometheus web interface loading
- Status → Targets showing both `prometheus` and `node` as UP

## Configuration Management

### Reloading Configuration

When you make changes to `prometheus.yml`, reload without restarting:

```bash
# Check configuration syntax first
promtool check config /etc/prometheus/prometheus.yml

# Reload configuration (hot reload)
curl -X POST http://localhost:9090/-/reload

# Alternative: restart service
systemctl restart prometheus
```

### Checking Logs

```bash
# View Prometheus logs
journalctl -u prometheus -f --no-pager

# View Node Exporter logs  
journalctl -u node_exporter -f --no-pager

# Check for errors
journalctl -u prometheus --since "10 minutes ago" | grep -i error
```

## Understanding What We Built

### Data Flow
```
Node Exporter (9100) → exposes metrics → Prometheus (9090) → scrapes metrics every 15s
```

### File Structure
```
/usr/local/bin/
├── prometheus          # Main binary
├── promtool           # Config validation tool
└── node_exporter      # System metrics exporter

/etc/prometheus/
├── prometheus.yml     # Main configuration
├── consoles/          # Console templates
└── console_libraries/ # Console libraries

/var/lib/prometheus/   # Time series database storage

/etc/systemd/system/
├── prometheus.service
└── node_exporter.service
```

## Common Issues and Quick Fixes

### Services Won't Start
```bash
# Check detailed status
systemctl status prometheus -l
systemctl status node_exporter -l

# Check permissions
ls -la /usr/local/bin/prometheus
ls -la /etc/prometheus/
ls -la /var/lib/prometheus/
```

### Permission Errors
```bash
# Fix ownership if needed
chown -R prometheus:prometheus /etc/prometheus /var/lib/prometheus
chown prometheus:prometheus /usr/local/bin/prometheus /usr/local/bin/promtool
chown node_exporter:node_exporter /usr/local/bin/node_exporter
```

### Configuration Errors
```bash
# Always validate config before reloading
promtool check config /etc/prometheus/prometheus.yml
```

## What We Accomplished

✅ **Prometheus installed and running** on port 9090  
✅ **Node Exporter installed and running** on port 9100  
✅ **systemd services** managing both processes  
✅ **Basic monitoring** of system metrics  
✅ **Web interface** accessible from your browser  
✅ **Configuration management** set up for future changes  

## What's Next?

Now that Prometheus and Node Exporter are running, let's add Grafana for beautiful visualizations!

**→ Continue to [Grafana Setup](03-grafana-setup.md)**

---

## Quick Navigation

- **Previous**: [Getting Started](01-getting-started.md) - Setup and prerequisites
- **Next**: [Grafana Setup](03-grafana-setup.md) - Install Grafana for visualizations  
- **Contents**: [README.md](README.md) - Full course outline
- **Reference**: [Quick Reference](08-quick-reference.md) - Commands and tips