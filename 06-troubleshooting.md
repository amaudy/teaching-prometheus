# Troubleshooting: Diagnostics and Problem Solving

This guide helps you diagnose and fix common issues you'll encounter when running a Prometheus monitoring stack.

## Overview

By the end of this section, you'll know how to:
- ✅ Diagnose service startup problems
- ✅ Fix configuration and networking issues
- ✅ Debug data collection and storage problems
- ✅ Resolve Grafana connectivity issues
- ✅ Use diagnostic tools effectively
- ✅ Prevent common operational problems

**Estimated time**: 30-40 minutes

## Basic Diagnostic Toolkit

### Essential Commands for Troubleshooting

```bash
# Service status checking
systemctl status prometheus node_exporter grafana-server
systemctl is-active prometheus node_exporter grafana-server
systemctl is-enabled prometheus node_exporter grafana-server

# Service logs
journalctl -u prometheus -f --no-pager
journalctl -u node_exporter -f --no-pager  
journalctl -u grafana-server -f --no-pager

# Recent errors only
journalctl -u prometheus --since "10 minutes ago" | grep -i error
journalctl -u grafana-server --since "5 minutes ago" | grep -i error

# Network connectivity
ss -tlnp | grep -E ':(9090|9100|3000)\s'
netstat -tlnp | grep -E ':(9090|9100|3000)\s'

# Process information
ps aux | grep -E '(prometheus|node_exporter|grafana)'
pgrep -fl prometheus
pgrep -fl grafana

# Configuration validation
promtool check config /etc/prometheus/prometheus.yml
promtool check rules /etc/prometheus/alert_rules.yml

# Quick connectivity tests
curl -I http://localhost:9090/
curl -I http://localhost:9100/
curl -I http://localhost:3000/
```

### Create a Comprehensive Health Check Script

```bash
cat > /usr/local/bin/monitoring-health.sh << 'EOF'
#!/bin/bash

echo "=== Prometheus Stack Health Check ==="
echo "Timestamp: $(date)"
echo

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to check service status
check_service() {
    local service=$1
    local port=$2
    
    echo -n "Checking $service... "
    
    if systemctl is-active "$service" &>/dev/null; then
        if ss -tlnp | grep ":$port " &>/dev/null; then
            echo -e "${GREEN}OK${NC}"
            return 0
        else
            echo -e "${YELLOW}Running but port $port not listening${NC}"
            return 1
        fi
    else
        echo -e "${RED}NOT RUNNING${NC}"
        return 1
    fi
}

# Check services
echo "=== Service Status ==="
check_service "prometheus" "9090"
check_service "node_exporter" "9100"
check_service "grafana-server" "3000"
echo

# Check endpoints
echo "=== Endpoint Tests ==="
check_endpoint() {
    local name=$1
    local url=$2
    local expected_code=${3:-200}
    
    echo -n "Testing $name... "
    
    if command -v curl &>/dev/null; then
        local response=$(curl -s -o /dev/null -w "%{http_code}" "$url" 2>/dev/null)
        if [ "$response" = "$expected_code" ]; then
            echo -e "${GREEN}OK ($response)${NC}"
        else
            echo -e "${RED}FAILED ($response)${NC}"
        fi
    else
        echo -e "${YELLOW}curl not available${NC}"
    fi
}

check_endpoint "Prometheus" "http://localhost:9090/"
check_endpoint "Node Exporter" "http://localhost:9100/"
check_endpoint "Grafana" "http://localhost:3000/"
echo

# Check Prometheus targets
echo "=== Prometheus Targets ==="
if command -v curl &>/dev/null && curl -s http://localhost:9090/ &>/dev/null; then
    echo -n "Checking target status... "
    local targets_up=$(curl -s "http://localhost:9090/api/v1/query?query=up" | grep -o '"value":\[.*,"1"\]' | wc -l)
    local targets_total=$(curl -s "http://localhost:9090/api/v1/query?query=up" | grep -o '"value":\[.*,"[01]"\]' | wc -l)
    
    if [ "$targets_up" -eq "$targets_total" ] && [ "$targets_total" -gt 0 ]; then
        echo -e "${GREEN}All $targets_total targets UP${NC}"
    else
        echo -e "${RED}$targets_up/$targets_total targets UP${NC}"
    fi
else
    echo -e "${RED}Cannot connect to Prometheus${NC}"
fi
echo

# System resources
echo "=== System Resources ==="
echo "Disk Usage:"
df -h | grep -E '(Filesystem|/$|/var)'
echo
echo "Memory Usage:"
free -h
echo
echo "Load Average:"
uptime
echo

# Check log files for recent errors
echo "=== Recent Errors ==="
echo "Prometheus errors in last 10 minutes:"
journalctl -u prometheus --since "10 minutes ago" | grep -i error | tail -3
echo
echo "Grafana errors in last 10 minutes:"
journalctl -u grafana-server --since "10 minutes ago" | grep -i error | tail -3
echo

echo "=== Health Check Complete ==="
EOF

chmod +x /usr/local/bin/monitoring-health.sh

# Test the health check
/usr/local/bin/monitoring-health.sh
```

## Common Problem Categories

### 1. Service Startup Issues

#### Problem: Services Won't Start

**Symptoms:**
- `systemctl start prometheus` fails
- Service shows as "failed" or "inactive"
- Error messages in logs

**Diagnostic Steps:**

```bash
# Check detailed service status
systemctl status prometheus -l

# Look for specific error messages
journalctl -u prometheus --since "5 minutes ago" --no-pager

# Check if binaries exist and are executable
ls -la /usr/local/bin/prometheus
ls -la /usr/local/bin/promtool
which prometheus

# Verify binary works
/usr/local/bin/prometheus --version
```

**Common Causes and Solutions:**

```bash
# Issue: Binary not found
# Solution: Reinstall or fix PATH
which prometheus
echo $PATH

# Issue: Permission denied
# Solution: Fix ownership and permissions
chown prometheus:prometheus /usr/local/bin/prometheus
chmod +x /usr/local/bin/prometheus

# Issue: User doesn't exist
# Solution: Create the user
id prometheus || useradd --no-create-home --shell /usr/sbin/nologin prometheus

# Issue: Directories don't exist or wrong permissions
ls -la /etc/prometheus/
ls -la /var/lib/prometheus/
chown -R prometheus:prometheus /etc/prometheus /var/lib/prometheus

# Issue: Configuration file missing or invalid
ls -la /etc/prometheus/prometheus.yml
promtool check config /etc/prometheus/prometheus.yml
```

#### Problem: Service Starts but Immediately Crashes

**Diagnostic Steps:**

```bash
# Check logs for crash details
journalctl -u prometheus --since "1 minute ago" -f

# Try running manually to see errors
sudo -u prometheus /usr/local/bin/prometheus \
  --config.file=/etc/prometheus/prometheus.yml \
  --storage.tsdb.path=/var/lib/prometheus

# Check if another process is using the port
ss -tlnp | grep :9090
lsof -i :9090
```

**Common Solutions:**

```bash
# Port already in use
# Find and stop conflicting process
sudo lsof -i :9090
sudo kill <PID>

# Invalid configuration
promtool check config /etc/prometheus/prometheus.yml

# Corrupted data directory
# WARNING: This deletes historical data!
systemctl stop prometheus
rm -rf /var/lib/prometheus/data/
mkdir -p /var/lib/prometheus/data
chown -R prometheus:prometheus /var/lib/prometheus
systemctl start prometheus
```

### 2. Configuration Problems

#### Problem: Configuration Reload Fails

**Symptoms:**
- `curl -X POST http://localhost:9090/-/reload` returns error
- Changes to prometheus.yml don't take effect
- Targets show as "down" after config changes

**Diagnostic Steps:**

```bash
# Always validate before reloading
promtool check config /etc/prometheus/prometheus.yml

# Check if web.enable-lifecycle is set
grep 'enable-lifecycle' /etc/systemd/system/prometheus.service

# Test reload endpoint accessibility
curl -v -X POST http://localhost:9090/-/reload
```

**Solutions:**

```bash
# Add lifecycle flag if missing
# Edit /etc/systemd/system/prometheus.service
# Add --web.enable-lifecycle to ExecStart line

# Example correct ExecStart:
# ExecStart=/usr/local/bin/prometheus \
#   --config.file=/etc/prometheus/prometheus.yml \
#   --storage.tsdb.path=/var/lib/prometheus \
#   --web.enable-lifecycle

# Reload systemd and restart
systemctl daemon-reload
systemctl restart prometheus

# Alternative: restart instead of reload
systemctl restart prometheus
```

#### Problem: Targets Show as "Down"

**Symptoms:**
- Prometheus UI shows targets with "DOWN" status
- Scrape errors in target details
- Missing metrics data

**Diagnostic Steps:**

```bash
# Check Prometheus targets page
# Visit: http://<your-ip>:9090/targets

# Test target connectivity manually
curl http://localhost:9100/metrics
curl http://localhost:8080/metrics

# Check if targets are correctly configured
grep -A 10 -B 2 "targets" /etc/prometheus/prometheus.yml

# Verify services are actually running
systemctl status node_exporter
ss -tlnp | grep :9100
```

**Common Target Issues:**

```bash
# Wrong port in configuration
# Check actual listening ports
ss -tlnp | grep -E ':(9100|8080|3903)'

# Wrong hostname/IP
# Use localhost for local services, not external IP
# Correct: targets: ["localhost:9100"]
# Wrong:   targets: ["157.245.57.132:9100"]

# Service not running
systemctl status node_exporter
systemctl start node_exporter

# Firewall blocking internal connections (rare)
# Test local connectivity
telnet localhost 9100
nc -zv localhost 9100
```

### 3. Network and Connectivity Issues

#### Problem: Can't Access Web Interfaces

**Symptoms:**
- Browser can't reach http://your-ip:9090
- Connection timeouts or refused connections
- Works locally but not remotely

**Diagnostic Steps:**

```bash
# Check if services are listening on correct interfaces
ss -tlnp | grep -E ':(9090|9100|3000)'

# Should show 0.0.0.0:PORT, not 127.0.0.1:PORT
# If showing 127.0.0.1, service is only accepting local connections

# Test local connectivity
curl http://localhost:9090/
curl http://127.0.0.1:9090/

# Test external connectivity (from another machine)
curl http://<your-server-ip>:9090/

# Check firewall rules
ufw status
iptables -L
```

**Solutions:**

```bash
# If service only listens on 127.0.0.1
# Check service configuration for bind address

# For Prometheus: check if --web.listen-address is set incorrectly
# Default should be 0.0.0.0:9090

# For Grafana: check /etc/grafana/grafana.ini
grep -E '^(http_addr|http_port)' /etc/grafana/grafana.ini

# Cloud firewall (DigitalOcean)
# Your Terraform should have configured this
# Check in DigitalOcean console under Networking > Firewalls

# Local firewall (if enabled)
ufw allow 9090
ufw allow 9100  
ufw allow 3000
```

#### Problem: Grafana Can't Connect to Prometheus

**Symptoms:**
- Grafana data source test fails
- "Data source is working" shows error
- Dashboards show "No data"

**Diagnostic Steps:**

```bash
# Test Prometheus connectivity from Grafana perspective
curl http://localhost:9090/api/v1/query?query=up

# Check Grafana logs for connection errors
journalctl -u grafana-server -f | grep -i prometheus

# Verify data source configuration in Grafana
# URL should be: http://localhost:9090 (not external IP)
# Access should be: Server (default)
```

**Solutions:**

```bash
# Wrong data source URL
# Correct: http://localhost:9090
# Wrong:   http://<external-ip>:9090
# Wrong:   http://127.0.0.1:9090 (sometimes)

# Prometheus not accessible
systemctl status prometheus
curl http://localhost:9090/

# Network policy blocking (rare in single-server setup)
# Test connectivity
telnet localhost 9090

# Grafana configuration issue
systemctl restart grafana-server
```

### 4. Data and Storage Problems

#### Problem: No Metrics Data or Gaps in Data

**Symptoms:**
- Graphs show no data or gaps
- Recent data missing
- Queries return empty results

**Diagnostic Steps:**

```bash
# Check if targets are being scraped
# Visit: http://<your-ip>:9090/targets

# Check if metrics are being ingested
# Query: rate(prometheus_tsdb_head_samples_appended_total[5m])

# Check storage space
df -h /var/lib/prometheus/

# Check for errors in Prometheus logs
journalctl -u prometheus --since "1 hour ago" | grep -i error

# Verify configuration
promtool check config /etc/prometheus/prometheus.yml
```

**Common Causes:**

```bash
# Targets down - fix target connectivity
systemctl status node_exporter

# Disk full - clean up or increase retention
df -h
du -sh /var/lib/prometheus/

# Scrape interval too long - check configuration
grep scrape_interval /etc/prometheus/prometheus.yml

# Time synchronization issues
timedatectl status
ntpstat
```

#### Problem: High Memory Usage

**Symptoms:**
- Prometheus consuming too much RAM
- System running out of memory
- OOM (Out of Memory) kills

**Diagnostic Steps:**

```bash
# Check memory usage
ps aux | grep prometheus
free -h
top -p $(pgrep prometheus)

# Check Prometheus memory metrics
# Query: prometheus_tsdb_head_series
# Query: prometheus_tsdb_symbol_table_size_bytes

# Check retention settings
grep retention /etc/systemd/system/prometheus.service
```

**Solutions:**

```bash
# Reduce retention time
# Edit /etc/systemd/system/prometheus.service
# Add or modify: --storage.tsdb.retention.time=30d

# Add size-based retention
# Add: --storage.tsdb.retention.size=10GB

# Reduce scrape frequency
# Edit /etc/prometheus/prometheus.yml
# Increase scrape_interval from 15s to 30s or 60s

# Enable WAL compression
# Add: --storage.tsdb.wal-compression

# Example updated service:
cat > /etc/systemd/system/prometheus.service << 'EOF'
[Unit]
Description=Prometheus
After=network.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/prometheus \
  --config.file=/etc/prometheus/prometheus.yml \
  --storage.tsdb.path=/var/lib/prometheus \
  --web.console.libraries=/etc/prometheus/console_libraries \
  --web.console.templates=/etc/prometheus/consoles \
  --storage.tsdb.retention.time=30d \
  --storage.tsdb.retention.size=10GB \
  --storage.tsdb.wal-compression \
  --web.enable-lifecycle
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl restart prometheus
```

### 5. Grafana-Specific Issues

#### Problem: Grafana Won't Start

**Diagnostic Steps:**

```bash
# Check service status
systemctl status grafana-server -l

# Check configuration
grafana-cli admin validate-config

# Check logs
journalctl -u grafana-server --since "5 minutes ago"

# Check database
ls -la /var/lib/grafana/
```

**Common Solutions:**

```bash
# Database corruption
systemctl stop grafana-server
# Backup and reset database (loses dashboards!)
cp /var/lib/grafana/grafana.db /var/lib/grafana/grafana.db.backup
rm /var/lib/grafana/grafana.db
systemctl start grafana-server

# Permission issues
chown -R grafana:grafana /var/lib/grafana
chown -R grafana:grafana /etc/grafana

# Port conflict
ss -tlnp | grep :3000
# Change port in /etc/grafana/grafana.ini if needed
```

#### Problem: Can't Login to Grafana

**Solutions:**

```bash
# Reset admin password
grafana-cli admin reset-admin-password newpassword

# Or reset via database
systemctl stop grafana-server
sqlite3 /var/lib/grafana/grafana.db "UPDATE user SET password = '59acf18b94d7eb0694c61e60ce44c110c7a683ac6a8f09580d626f90f4a242000746579358d77dd9e570e83fa24faa88a8a6', salt = 'F3FAxVm33R' WHERE login = 'admin';"
systemctl start grafana-server
# Default password is now 'admin'
```

### 6. Performance Issues

#### Problem: Slow Queries or High CPU

**Diagnostic Steps:**

```bash
# Check system resources
top
htop
iostat -x 1

# Check Prometheus query performance
# Visit: http://<your-ip>:9090/graph
# Use Query Inspector for slow queries

# Check for expensive queries
# Query: topk(10, prometheus_engine_query_duration_seconds)
```

**Solutions:**

```bash
# Optimize query patterns
# Avoid: rate(node_cpu_seconds_total[1h])  # Too wide range
# Use:   rate(node_cpu_seconds_total[5m])  # Reasonable range

# Increase query timeout
# Edit /etc/systemd/system/prometheus.service
# Add: --query.timeout=2m

# Reduce cardinality
# Check high-cardinality metrics
# Query: topk(10, count by (__name__)({__name__=~".+"}))

# Use recording rules for expensive queries
cat > /etc/prometheus/recording_rules.yml << 'EOF'
groups:
- name: node_recording_rules
  interval: 30s
  rules:
  - record: node:cpu_utilisation:rate5m
    expr: 1 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m])))
EOF

# Add to prometheus.yml
# rule_files:
#   - "recording_rules.yml"
```

## Advanced Troubleshooting Techniques

### Using Prometheus's Built-in Debugging

```bash
# Enable debug logging (temporarily)
# Add to prometheus.service: --log.level=debug
# Then: systemctl restart prometheus

# Check configuration via API
curl http://localhost:9090/api/v1/status/config

# Check target discovery
curl http://localhost:9090/api/v1/targets

# Check rules
curl http://localhost:9090/api/v1/rules

# Check TSDB stats
curl http://localhost:9090/api/v1/status/tsdb
```

### Network Debugging Tools

```bash
# Install additional tools if needed
apt-get install -y netcat-openbsd telnet tcpdump

# Test connectivity
nc -zv localhost 9090
telnet localhost 9100

# Monitor network traffic
tcpdump -i lo port 9090

# Check DNS resolution (if using hostnames)
dig prometheus.example.com
nslookup prometheus.example.com
```

### File System and Permission Debugging

```bash
# Check file permissions recursively
find /etc/prometheus -not -user prometheus -ls
find /var/lib/prometheus -not -user prometheus -ls

# Check disk usage and inodes
df -h
df -i
du -sh /var/lib/prometheus/*

# Check for file locks
lsof | grep prometheus

# Monitor file access
strace -f -e trace=file -p $(pgrep prometheus)
```

## Preventive Measures

### Monitoring Your Monitoring

```bash
# Create alerts for the monitoring stack itself
cat >> /etc/prometheus/alert_rules.yml << 'EOF'

- name: monitoring-health
  rules:
  - alert: PrometheusDown
    expr: up{job="prometheus"} == 0
    for: 1m
    labels:
      severity: critical
    annotations:
      summary: "Prometheus is down"
      description: "Prometheus has been down for more than 1 minute"

  - alert: GrafanaDown  
    expr: up{job="grafana"} == 0
    for: 1m
    labels:
      severity: critical
    annotations:
      summary: "Grafana is down"

  - alert: HighPrometheusDiskUsage
    expr: (node_filesystem_size_bytes{mountpoint="/var/lib/prometheus"} - node_filesystem_free_bytes{mountpoint="/var/lib/prometheus"}) / node_filesystem_size_bytes{mountpoint="/var/lib/prometheus"} > 0.8
    for: 5m
    labels:
      severity: warning
    annotations:
      summary: "Prometheus disk usage high"

  - alert: PrometheusConfigReloadFailed
    expr: prometheus_config_last_reload_successful != 1
    for: 5m
    labels:
      severity: warning
    annotations:
      summary: "Prometheus config reload failed"
EOF
```

### Regular Maintenance Tasks

```bash
# Create maintenance script
cat > /usr/local/bin/prometheus-maintenance.sh << 'EOF'
#!/bin/bash

echo "=== Prometheus Maintenance $(date) ==="

# Check service health
echo "Checking service status..."
systemctl is-active prometheus node_exporter grafana-server

# Validate configuration
echo "Validating configuration..."
promtool check config /etc/prometheus/prometheus.yml

if [ -f /etc/prometheus/alert_rules.yml ]; then
    promtool check rules /etc/prometheus/alert_rules.yml
fi

# Check disk space
echo "Checking disk space..."
df -h /var/lib/prometheus
df -h /var/lib/grafana

# Check recent errors
echo "Recent errors (last 24 hours):"
journalctl -u prometheus --since "24 hours ago" | grep -i error | tail -5
journalctl -u grafana-server --since "24 hours ago" | grep -i error | tail -5

# Performance check
echo "Quick performance check..."
ps aux | grep -E '(prometheus|grafana)' | grep -v grep

echo "=== Maintenance complete ==="
EOF

chmod +x /usr/local/bin/prometheus-maintenance.sh

# Run weekly via cron
echo "0 6 * * 0 /usr/local/bin/prometheus-maintenance.sh > /var/log/prometheus-maintenance.log 2>&1" | crontab -
```

## Emergency Recovery Procedures

### Complete Service Reset

```bash
# If everything is broken, full reset:
echo "WARNING: This will reset all services and lose data!"
read -p "Continue? (yes/no): " confirm
if [ "$confirm" = "yes" ]; then
    # Stop all services
    systemctl stop prometheus node_exporter grafana-server
    
    # Reset Prometheus data (loses historical data)
    rm -rf /var/lib/prometheus/data/
    mkdir -p /var/lib/prometheus/data
    chown -R prometheus:prometheus /var/lib/prometheus
    
    # Reset Grafana database (loses dashboards)
    rm -f /var/lib/grafana/grafana.db
    
    # Start services
    systemctl start node_exporter prometheus grafana-server
    
    echo "Services reset. Reconfigure Grafana data sources and dashboards."
fi
```

### Configuration Backup and Restore

```bash
# Backup configuration
tar -czf /tmp/prometheus-config-backup-$(date +%Y%m%d).tar.gz \
    /etc/prometheus/ \
    /etc/systemd/system/prometheus.service \
    /etc/systemd/system/node_exporter.service

# Restore from backup
# tar -xzf /tmp/prometheus-config-backup-YYYYMMDD.tar.gz -C /
```

## Key Troubleshooting Principles

✅ **Start with the basics**: Service status, logs, connectivity  
✅ **Follow the data flow**: Check each step from collection to visualization  
✅ **Use built-in tools**: promtool, systemctl, journalctl  
✅ **Isolate the problem**: Test components individually  
✅ **Check recent changes**: What changed before the problem started?  
✅ **Monitor the monitoring**: Set up alerts for your monitoring stack  
✅ **Document solutions**: Keep a record of fixes for future reference  

## What We Learned

This troubleshooting guide covered:
- **Systematic diagnosis** of common monitoring stack issues
- **Essential tools** for debugging Prometheus and Grafana
- **Step-by-step solutions** for the most frequent problems
- **Preventive measures** to avoid issues before they occur
- **Emergency procedures** for critical failures

## What's Next?

Now that you can troubleshoot issues, let's learn how to make your monitoring stack production-ready!

**→ Continue to [Production Ready](07-production-ready.md)**

---

## Quick Navigation

- **Previous**: [Hands-on Exercises](05-hands-on-exercises.md) - Practical monitoring scenarios
- **Next**: [Production Ready](07-production-ready.md) - Security and performance optimization
- **Contents**: [README.md](README.md) - Full course outline  
- **Reference**: [Quick Reference](08-quick-reference.md) - Commands and tips