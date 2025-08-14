# Grafana Setup: Visualization and Dashboards

This guide walks you through installing Grafana and connecting it to your Prometheus instance for beautiful visualizations and dashboards.

## Overview

By the end of this section, you'll have:
- ✅ Grafana running on port 3000
- ✅ Prometheus configured as a data source  
- ✅ Popular monitoring dashboards imported
- ✅ Understanding of Grafana's interface and capabilities

**Estimated time**: 10-15 minutes

## Prerequisites

Before starting:
- Prometheus and Node Exporter running (from previous section)
- SSH connection to your server  
- Firewall configured to allow port 3000

## Step 1: Install Grafana

### Add Grafana Repository

Grafana provides official APT packages. Let's add their repository:

```bash
# Install prerequisites
apt-get update
apt-get install -y software-properties-common wget

# Add Grafana GPG key
wget -q -O /usr/share/keyrings/grafana.key https://apt.grafana.com/gpg.key

# Add Grafana repository
echo "deb [signed-by=/usr/share/keyrings/grafana.key] https://apt.grafana.com stable main" | tee -a /etc/apt/sources.list.d/grafana.list
```

### Install Grafana Package

```bash
# Update package list and install Grafana
apt-get update
apt-get install -y grafana

# Verify installation
grafana --version
```

**Why APT package?**
- Automatic updates available
- Includes systemd service configuration
- Handles dependencies correctly
- Standard package management

## Step 2: Start Grafana Service

```bash
# Enable Grafana to start on boot
systemctl enable grafana-server

# Start Grafana service
systemctl start grafana-server

# Check service status
systemctl status grafana-server --no-pager
```

You should see Grafana as `active (running)`.

## Step 3: Verify Installation

### Check Port and Process

```bash
# Verify Grafana is listening on port 3000
ss -tlnp | grep :3000

# Test local connection
curl http://localhost:3000/
```

Expected output shows Grafana listening on port 3000.

### Access Web Interface

Open your browser and visit:
```
http://<your-droplet-ip>:3000
```

You should see:
- Grafana login page
- Default credentials: `admin` / `admin`
- Prompt to change password on first login

**Change the default password!** This is important for security.

## Step 4: Configure Prometheus Data Source

### Login and Initial Setup

1. **Login** with `admin` / `admin`
2. **Change password** when prompted (use something secure!)
3. You'll see the Grafana welcome screen

### Add Prometheus Data Source

1. **Navigate**: Click the gear icon (⚙️) → "Data Sources"
2. **Add data source**: Click "Add data source" 
3. **Select Prometheus**: Click on "Prometheus" from the list
4. **Configure connection**:
   - **Name**: `Prometheus` (default is fine)
   - **URL**: `http://localhost:9090` (not your external IP!)
   - **Access**: `Server (default)`
   - **HTTP Method**: `GET` (default)
   - Leave other settings as default

5. **Save & Test**: Click "Save & Test" at the bottom

You should see: ✅ "Data source is working"

**Troubleshooting data source connection:**
```bash
# If connection fails, verify Prometheus is running
systemctl status prometheus
curl http://localhost:9090/api/v1/query?query=up

# Check Grafana logs
journalctl -u grafana-server -f
```

## Step 5: Import Popular Dashboards

Instead of building dashboards from scratch, let's import some excellent pre-built ones.

### Import Node Exporter Dashboard

1. **Navigate**: Click "+" → "Import"
2. **Dashboard ID**: Enter `1860` 
3. **Load**: Click "Load"
4. **Configure**:
   - **Name**: "Node Exporter Full" (default)
   - **Prometheus**: Select "Prometheus" data source
5. **Import**: Click "Import"

**Dashboard 1860** provides comprehensive system monitoring:
- CPU usage and load
- Memory utilization  
- Disk space and I/O
- Network traffic
- System uptime and more

### Import Prometheus Stats Dashboard

1. **Import another**: "+" → "Import"  
2. **Dashboard ID**: Enter `3662`
3. **Load and configure** the same way
4. **Import**: Click "Import"

**Dashboard 3662** monitors Prometheus itself:
- Ingestion rate
- Query performance
- Storage usage
- Target status

### More Useful Dashboards

Try importing these popular dashboard IDs:

- **11074**: Node Exporter for Prometheus Dashboard (alternative view)
- **7362**: MySQL Overview (if you add MySQL monitoring later)
- **893**: Apache Overview (if you add Apache monitoring later)

## Step 6: Explore Your Dashboards

### Navigate Dashboards

1. **Home icon** (🏠) → "Home"
2. **Recent dashboards** show your imported dashboards
3. **Browse** folder shows all available dashboards

### Understanding the Interface

**Key Grafana concepts:**

- **Dashboard**: Collection of panels showing related metrics
- **Panel**: Individual visualization (graph, table, etc.)
- **Query**: PromQL expression that fetches data
- **Time range**: Controls what time period to display
- **Refresh**: How often to update the display

### Explore Node Exporter Dashboard

Click on "Node Exporter Full" dashboard:

**System Overview section shows:**
- Current CPU, Memory, and Disk usage
- System load and uptime
- Network interface status

**Detailed sections include:**
- CPU usage by core and mode
- Memory breakdown (used, cached, available)
- Disk space by mount point
- Network traffic by interface

### Time Range Controls

**Top-right corner controls:**
- **Time picker**: Last 1h, 6h, 24h, etc.
- **Refresh**: 5s, 30s, 1m auto-refresh options
- **Zoom**: Click and drag on any graph to zoom in

Try different time ranges to see how your system performed over time.

## Step 7: Basic Dashboard Customization

### Edit a Panel

1. **Hover** over any panel title
2. **Click** the dropdown arrow → "Edit"
3. **See the query**: PromQL expression powering the visualization
4. **Cancel** to go back (don't save changes yet)

### Create a Simple Panel

1. **Add panel**: Click "Add panel" icon
2. **Choose visualization**: Graph, Table, Stat, etc.
3. **Add query**: Try this simple query:
   ```promql
   up
   ```
4. **See result**: Shows which targets are up (1) or down (0)
5. **Save dashboard**: Click "Save" (💾) icon

**This query shows:**
- `up{job="prometheus"}` = 1 (Prometheus is running)
- `up{job="node"}` = 1 (Node Exporter is running)

## Step 8: Understanding Grafana Configuration

### Configuration File

Grafana's main configuration file:
```bash
# View Grafana configuration
cat /etc/grafana/grafana.ini | grep -v '^#' | grep -v '^$'
```

**Key settings you might customize:**
- `http_port = 3000` (default port)
- `admin_user = admin` (default admin user)
- `admin_password =` (set initial password here instead of prompt)

### Data Directory

```bash
# Grafana stores data here
ls -la /var/lib/grafana/

# This includes:
# - SQLite database (users, dashboards, etc.)
# - Plugins
# - Session data
```

### Service Management

```bash
# Common Grafana service commands
systemctl status grafana-server
systemctl restart grafana-server  
systemctl stop grafana-server
systemctl start grafana-server

# View logs
journalctl -u grafana-server -f
```

## Step 9: Security Considerations

### Change Admin Password

If you haven't already:
1. **User menu** (bottom left) → "Admin" → "Users"
2. **Click** on "admin" user  
3. **Change password** to something secure

### Additional Security

For production environments:
```bash
# Disable anonymous access (edit grafana.ini)
# [auth.anonymous]
# enabled = false

# Enable HTTPS (requires certificates)
# [server] 
# protocol = https
# cert_file = /path/to/cert.pem
# cert_key = /path/to/cert.key
```

## Troubleshooting Common Issues

### Can't Access Grafana Web Interface

```bash
# Check service status
systemctl status grafana-server

# Check if port 3000 is listening
ss -tlnp | grep :3000

# Check firewall (should be open from Terraform)
# If needed: ufw allow 3000

# Check Grafana logs
journalctl -u grafana-server --since "10 minutes ago"
```

### Data Source Connection Failed

```bash
# Verify Prometheus is running and accessible
curl http://localhost:9090/api/v1/query?query=up

# Check if URL is correct (should be localhost:9090, not external IP)
# Verify Grafana can reach Prometheus:
curl -v http://localhost:9090/ 
```

### Dashboard Shows "No Data"

1. **Check time range**: Is it appropriate for your data?
2. **Verify data source**: Is Prometheus selected correctly?
3. **Test query**: Use Query Inspector to see actual PromQL queries
4. **Check Prometheus**: Visit http://your-ip:9090 and test queries there

### Grafana Won't Start

```bash
# Check detailed service status
systemctl status grafana-server -l

# Check logs for errors
journalctl -u grafana-server --since "5 minutes ago" | grep -i error

# Verify configuration syntax
grafana-cli admin validate-config
```

## What We Accomplished

✅ **Grafana installed and running** on port 3000  
✅ **Prometheus data source** configured and tested  
✅ **Professional dashboards** imported and working  
✅ **System monitoring** visualization in place  
✅ **Interface knowledge** to navigate and customize  
✅ **Security basics** with changed admin password  

## Understanding Your Stack

Now you have a complete monitoring stack:

```
Node Exporter → Prometheus → Grafana → Beautiful Dashboards
    (9100)        (9090)      (3000)
```

**Data flow:**
1. **Node Exporter** exposes system metrics
2. **Prometheus** scrapes and stores metrics  
3. **Grafana** queries Prometheus and visualizes data
4. **You** get insights from dashboards and alerts

## What's Next?

Now that you can visualize your metrics, let's learn how to query them directly with PromQL!

**→ Continue to [First Queries](04-first-queries.md)**

---

## Quick Navigation

- **Previous**: [Basic Installation](02-basic-installation.md) - Prometheus and Node Exporter setup
- **Next**: [First Queries](04-first-queries.md) - Learn PromQL and explore metrics  
- **Contents**: [README.md](README.md) - Full course outline
- **Reference**: [Quick Reference](08-quick-reference.md) - Commands and tips