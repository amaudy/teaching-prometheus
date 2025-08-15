# Production Ready: Security, Performance, and Operations

This guide transforms your learning environment into a production-ready monitoring infrastructure with security hardening, performance optimization, and operational best practices.

## Overview

By the end of this section, you'll have:
- ✅ Secured your monitoring stack with authentication and encryption
- ✅ Optimized performance for scale and efficiency  
- ✅ Implemented backup and disaster recovery procedures
- ✅ Set up comprehensive monitoring of your monitoring stack
- ✅ Applied operational best practices for long-term maintenance

**Estimated time**: 60-90 minutes

## Prerequisites

Before starting:
- Complete monitoring stack from previous sections
- Understanding of basic security concepts
- Administrative access to your server
- Knowledge of your organization's security requirements

## Security Hardening

### 1. Change Default Passwords

**Grafana Admin Password:**

If you haven't already changed it:

```bash
# Method 1: Via Grafana CLI
grafana-cli admin reset-admin-password "your-secure-password-here"

# Method 2: Via configuration file
systemctl stop grafana-server

# Edit Grafana config
nano /etc/grafana/grafana.ini

# Find [security] section and set:
# admin_user = admin
# admin_password = your-secure-password-here

systemctl start grafana-server
```

**Generate Strong Passwords:**

```bash
# Generate random passwords
openssl rand -base64 32
# or
pwgen -s 32 1
# or  
dd if=/dev/urandom bs=1 count=32 2>/dev/null | base64 -w 0
```

### 2. Enable Authentication for Prometheus

Prometheus doesn't have built-in authentication, so we'll use basic HTTP auth:

```bash
# Install Apache utilities for htpasswd
apt-get install -y apache2-utils

# Create password file for Prometheus
htpasswd -c /etc/prometheus/.htpasswd prometheus_admin

# Set proper permissions
chown prometheus:prometheus /etc/prometheus/.htpasswd
chmod 640 /etc/prometheus/.htpasswd

# Create web configuration file
cat > /etc/prometheus/web-config.yml << 'EOF'
basic_auth_users:
  prometheus_admin: $2y$10$...  # This will be the bcrypt hash from htpasswd
EOF

# Get the hash from htpasswd file and update web-config.yml
HASH=$(cat /etc/prometheus/.htpasswd | cut -d: -f2)
sed -i "s/\$2y\$10\$\.\.\./$HASH/" /etc/prometheus/web-config.yml

chown prometheus:prometheus /etc/prometheus/web-config.yml
chmod 640 /etc/prometheus/web-config.yml
```

**Update Prometheus service to use authentication:**

```bash
# Edit Prometheus service file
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
  --web.enable-lifecycle \
  --web.config.file=/etc/prometheus/web-config.yml
Restart=on-failure
LimitNOFILE=65536

[Install]
WantedBy=multi-user.target
EOF

# Reload and restart
systemctl daemon-reload
systemctl restart prometheus

# Test authentication
curl -u prometheus_admin:your-password http://localhost:9090/
```

### 3. TLS/HTTPS Setup with Reverse Proxy

For production, use HTTPS with a reverse proxy:

```bash
# Install Nginx
apt-get update
apt-get install -y nginx certbot python3-certbot-nginx

# Create Nginx configuration for monitoring services
cat > /etc/nginx/sites-available/monitoring << 'EOF'
server {
    listen 80;
    server_name monitoring.yourdomain.com;  # Replace with your domain
    
    # Redirect HTTP to HTTPS
    return 301 https://$server_name$request_uri;
}

server {
    listen 443 ssl http2;
    server_name monitoring.yourdomain.com;  # Replace with your domain
    
    # SSL configuration (will be added by certbot)
    
    # Security headers
    add_header X-Frame-Options DENY;
    add_header X-Content-Type-Options nosniff;
    add_header X-XSS-Protection "1; mode=block";
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
    
    # Prometheus
    location /prometheus/ {
        proxy_pass http://localhost:9090/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        
        # Basic auth at proxy level (optional, additional security)
        # auth_basic "Prometheus";
        # auth_basic_user_file /etc/nginx/.htpasswd;
    }
    
    # Grafana  
    location /grafana/ {
        proxy_pass http://localhost:3000/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        
        # WebSocket support for live updates
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
    }
    
    # Default redirect to Grafana
    location / {
        return 301 /grafana/;
    }
}
EOF

# Enable the site
ln -s /etc/nginx/sites-available/monitoring /etc/nginx/sites-enabled/
nginx -t

# If you have a domain name, get SSL certificate
# certbot --nginx -d monitoring.yourdomain.com

# Otherwise, create self-signed certificate for testing
mkdir -p /etc/ssl/private
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /etc/ssl/private/monitoring.key \
    -out /etc/ssl/certs/monitoring.crt \
    -subj "/C=US/ST=State/L=City/O=Organization/CN=monitoring.local"

# Update Nginx config for self-signed cert
sed -i '/# SSL configuration/a\    ssl_certificate /etc/ssl/certs/monitoring.crt;\n    ssl_certificate_key /etc/ssl/private/monitoring.key;' /etc/nginx/sites-available/monitoring

systemctl restart nginx
```

**Update Grafana for reverse proxy:**

```bash
# Configure Grafana for subpath
cat >> /etc/grafana/grafana.ini << 'EOF'

[server]
root_url = https://monitoring.yourdomain.com/grafana/
serve_from_sub_path = true
EOF

systemctl restart grafana-server
```

### 4. Firewall Configuration

Secure your server by blocking direct access to monitoring ports:

```bash
# Install and configure UFW
apt-get install -y ufw

# Default policies
ufw default deny incoming
ufw default allow outgoing

# Allow SSH (essential!)
ufw allow ssh
ufw allow 22/tcp

# Allow HTTP/HTTPS for reverse proxy
ufw allow 80/tcp
ufw allow 443/tcp

# Deny direct access to monitoring ports
ufw deny 9090/tcp
ufw deny 9100/tcp  
ufw deny 3000/tcp

# Enable firewall
ufw --force enable

# Check status
ufw status verbose
```

### 5. System User Security

```bash
# Ensure monitoring users can't login
usermod -s /usr/sbin/nologin prometheus
usermod -s /usr/sbin/nologin node_exporter
usermod -s /usr/sbin/nologin grafana

# Remove unnecessary packages
apt-get autoremove -y
apt-get autoclean

# Update system
apt-get update && apt-get upgrade -y

# Enable automatic security updates
apt-get install -y unattended-upgrades
dpkg-reconfigure -plow unattended-upgrades
```

## Performance Optimization

### 1. Storage Configuration

**Optimize Prometheus storage settings:**

```bash
# Update Prometheus service with performance optimizations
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
  --storage.tsdb.retention.time=30d \
  --storage.tsdb.retention.size=20GB \
  --storage.tsdb.wal-compression \
  --storage.tsdb.head-chunks-write-queue-size=1000 \
  --web.enable-lifecycle \
  --web.config.file=/etc/prometheus/web-config.yml \
  --query.timeout=5m \
  --query.max-concurrency=20
Restart=on-failure
LimitNOFILE=65536
LimitNPROC=65536

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl restart prometheus
```

**Explanation of optimization flags:**
- `--storage.tsdb.retention.time=30d` - Keep 30 days of data
- `--storage.tsdb.retention.size=20GB` - Limit storage to 20GB
- `--storage.tsdb.wal-compression` - Compress write-ahead log
- `--storage.tsdb.head-chunks-write-queue-size=1000` - Increase write buffer
- `--query.timeout=5m` - Prevent runaway queries
- `--query.max-concurrency=20` - Limit concurrent queries

### 2. Scrape Configuration Optimization

**Optimize collection frequency based on needs:**

```bash
cat > /etc/prometheus/prometheus.yml << 'EOF'
global:
  scrape_interval: 30s      # Reduced from 15s to lower load
  evaluation_interval: 30s  # How often to evaluate rules
  external_labels:
    cluster: 'production'
    region: 'singapore'
    environment: 'prod'

rule_files:
  - "alert_rules.yml"
  - "recording_rules.yml"

alerting:
  alertmanagers:
    - static_configs:
        - targets:
          # - alertmanager:9093

scrape_configs:
  - job_name: "prometheus"
    scrape_interval: 60s    # Self-monitoring less frequent
    static_configs:
      - targets: ["localhost:9090"]
      
  - job_name: "node"
    scrape_interval: 15s    # System metrics more frequent
    static_configs:
      - targets: ["localhost:9100"]
    metric_relabel_configs:
      # Drop unused high-cardinality metrics
      - source_labels: [__name__]
        regex: 'node_filesystem_files.*'
        action: drop
      - source_labels: [__name__]
        regex: 'node_filesystem_files_free.*'
        action: drop

  - job_name: "webapp"
    scrape_interval: 10s    # Application metrics
    static_configs:
      - targets: ["localhost:8080"]
    scrape_timeout: 5s
EOF

# Validate and reload
promtool check config /etc/prometheus/prometheus.yml
curl -X POST http://localhost:9090/-/reload
```

### 3. Recording Rules for Expensive Queries

Create pre-computed metrics for dashboard queries:

```bash
cat > /etc/prometheus/recording_rules.yml << 'EOF'
groups:
- name: node_recording_rules
  interval: 30s
  rules:
  - record: node:cpu_utilisation:rate5m
    expr: |
      1 - (
        avg by (instance) (
          rate(node_cpu_seconds_total{mode="idle"}[5m])
        )
      )
  
  - record: node:memory_utilisation:ratio
    expr: |
      1 - (
        node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes
      )
  
  - record: node:filesystem_utilisation:ratio
    expr: |
      1 - (
        node_filesystem_avail_bytes / node_filesystem_size_bytes
      )
  
  - record: node:network_receive_bytes:rate5m
    expr: |
      rate(node_network_receive_bytes_total[5m])
  
  - record: node:network_transmit_bytes:rate5m
    expr: |
      rate(node_network_transmit_bytes_total[5m])

- name: application_recording_rules
  interval: 30s
  rules:
  - record: webapp:request_rate:rate5m
    expr: |
      sum(rate(webapp_requests_total[5m]))
  
  - record: webapp:error_rate:ratio5m
    expr: |
      sum(rate(webapp_requests_total{status="500"}[5m])) / 
      sum(rate(webapp_requests_total[5m]))
  
  - record: webapp:response_time:quantile95_5m
    expr: |
      histogram_quantile(0.95, 
        sum(rate(webapp_request_duration_seconds_bucket[5m])) by (le)
      )
EOF

# Add recording rules to prometheus config
# (already included in the config above)

# Validate and reload
promtool check rules /etc/prometheus/recording_rules.yml
curl -X POST http://localhost:9090/-/reload
```

### 4. System-Level Optimizations

```bash
# Increase file descriptor limits
cat >> /etc/security/limits.conf << 'EOF'
prometheus soft nofile 65536
prometheus hard nofile 65536
grafana soft nofile 65536
grafana hard nofile 65536
EOF

# Kernel optimizations for time series workload
cat >> /etc/sysctl.conf << 'EOF'

# Prometheus optimizations
vm.max_map_count = 262144
vm.swappiness = 1
net.core.somaxconn = 8192
EOF

# Apply immediately
sysctl -p

# Create dedicated mount for Prometheus data (if using separate disk)
# This is optional but recommended for production
# mkdir -p /mnt/prometheus-data
# echo "/dev/sdb1 /mnt/prometheus-data ext4 defaults,noatime 0 2" >> /etc/fstab
# mount -a
# rsync -av /var/lib/prometheus/ /mnt/prometheus-data/
# Update service to use new path
```

## Backup and Disaster Recovery

### 1. Data Backup Strategy

```bash
# Create comprehensive backup script
cat > /usr/local/bin/monitoring-backup.sh << 'EOF'
#!/bin/bash

# Configuration
BACKUP_DIR="/backup/monitoring"
DATE=$(date +%Y%m%d_%H%M%S)
RETENTION_DAYS=30

# Create backup directory
mkdir -p "$BACKUP_DIR"

echo "=== Monitoring Backup Started: $DATE ==="

# Function to backup with error checking
backup_item() {
    local source="$1"
    local dest="$2"
    local description="$3"
    
    echo "Backing up $description..."
    if tar -czf "$dest" -C / "$source" 2>/dev/null; then
        echo "✓ $description backed up successfully"
        ls -lh "$dest"
    else
        echo "✗ Failed to backup $description"
        return 1
    fi
}

# Stop services for consistent backup
echo "Stopping services for consistent backup..."
systemctl stop prometheus grafana-server

# Backup Prometheus
backup_item "etc/prometheus" "$BACKUP_DIR/prometheus_config_$DATE.tar.gz" "Prometheus configuration"
backup_item "var/lib/prometheus" "$BACKUP_DIR/prometheus_data_$DATE.tar.gz" "Prometheus data"

# Backup Grafana  
backup_item "etc/grafana" "$BACKUP_DIR/grafana_config_$DATE.tar.gz" "Grafana configuration"
backup_item "var/lib/grafana" "$BACKUP_DIR/grafana_data_$DATE.tar.gz" "Grafana data"

# Backup systemd services
backup_item "etc/systemd/system/prometheus.service" "$BACKUP_DIR/systemd_prometheus_$DATE.tar.gz" "Prometheus service"
backup_item "etc/systemd/system/node_exporter.service" "$BACKUP_DIR/systemd_node_exporter_$DATE.tar.gz" "Node Exporter service"

# Backup Nginx config (if using reverse proxy)
if [ -f /etc/nginx/sites-available/monitoring ]; then
    backup_item "etc/nginx/sites-available/monitoring" "$BACKUP_DIR/nginx_monitoring_$DATE.tar.gz" "Nginx configuration"
fi

# Restart services
echo "Restarting services..."
systemctl start prometheus grafana-server

# Cleanup old backups
echo "Cleaning up backups older than $RETENTION_DAYS days..."
find "$BACKUP_DIR" -name "*.tar.gz" -mtime +$RETENTION_DAYS -delete

# Create backup inventory
echo "Creating backup inventory..."
cat > "$BACKUP_DIR/backup_inventory_$DATE.txt" << INVENTORY
Backup Date: $DATE
System: $(hostname)
Kernel: $(uname -r)
Prometheus Version: $(/usr/local/bin/prometheus --version | head -1)
Grafana Version: $(grafana --version)

Files in this backup:
$(ls -lh "$BACKUP_DIR"/*$DATE*)

Disk usage:
$(du -sh "$BACKUP_DIR")
INVENTORY

echo "=== Backup completed: $DATE ==="
echo "Backup location: $BACKUP_DIR"
echo "Total size: $(du -sh "$BACKUP_DIR" | cut -f1)"
EOF

chmod +x /usr/local/bin/monitoring-backup.sh

# Test the backup script
/usr/local/bin/monitoring-backup.sh

# Schedule daily backups at 2 AM
echo "0 2 * * * /usr/local/bin/monitoring-backup.sh >> /var/log/monitoring-backup.log 2>&1" | crontab -

# Create log rotation for backup logs
cat > /etc/logrotate.d/monitoring-backup << 'EOF'
/var/log/monitoring-backup.log {
    weekly
    rotate 4
    compress
    missingok
    notifempty
}
EOF
```

### 2. Configuration Version Control

```bash
# Initialize git repository for configuration tracking
cd /etc/prometheus
git init
git config user.name "Monitoring Admin"
git config user.email "admin@yourdomain.com"

# Create .gitignore
cat > .gitignore << 'EOF'
data/
*.db
*.tmp
.htpasswd
web-config.yml
EOF

# Initial commit
git add .
git commit -m "Initial Prometheus configuration"

# Create update hook for automatic commits
cat > /usr/local/bin/prometheus-config-commit.sh << 'EOF'
#!/bin/bash
cd /etc/prometheus
if [ -n "$(git status --porcelain)" ]; then
    git add .
    git commit -m "Automatic config update: $(date)"
fi
EOF

chmod +x /usr/local/bin/prometheus-config-commit.sh

# Run after each config change
echo "0 */6 * * * /usr/local/bin/prometheus-config-commit.sh" | crontab -l | crontab -
```

### 3. Disaster Recovery Plan

```bash
# Create disaster recovery documentation
cat > /usr/local/share/monitoring-disaster-recovery.md << 'EOF'
# Monitoring Stack Disaster Recovery

## Full System Recovery

### 1. Fresh System Setup
```bash
# Install base packages
apt-get update
apt-get install -y wget curl tar

# Create users
useradd --no-create-home --shell /usr/sbin/nologin prometheus
useradd --no-create-home --shell /usr/sbin/nologin node_exporter
```

### 2. Restore from Backup
```bash
# Extract configurations
tar -xzf prometheus_config_YYYYMMDD_HHMMSS.tar.gz -C /
tar -xzf grafana_config_YYYYMMDD_HHMMSS.tar.gz -C /

# Extract data (optional - loses recent data)
tar -xzf prometheus_data_YYYYMMDD_HHMMSS.tar.gz -C /
tar -xzf grafana_data_YYYYMMDD_HHMMSS.tar.gz -C /

# Restore services
tar -xzf systemd_prometheus_YYYYMMDD_HHMMSS.tar.gz -C /
tar -xzf systemd_node_exporter_YYYYMMDD_HHMMSS.tar.gz -C /

# Fix permissions
chown -R prometheus:prometheus /etc/prometheus /var/lib/prometheus
chown -R grafana:grafana /etc/grafana /var/lib/grafana

# Reload and start
systemctl daemon-reload
systemctl enable --now prometheus node_exporter grafana-server
```

### 3. Verification
```bash
# Check services
systemctl status prometheus node_exporter grafana-server

# Check connectivity
curl http://localhost:9090/
curl http://localhost:3000/

# Verify data
# Check Prometheus targets and recent data
# Check Grafana dashboards and data sources
```
EOF
```

## Monitoring Your Monitoring

### 1. Comprehensive Health Monitoring

```bash
# Update alert rules with monitoring stack alerts
cat >> /etc/prometheus/alert_rules.yml << 'EOF'

- name: monitoring-infrastructure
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

  - alert: NodeExporterDown
    expr: up{job="node"} == 0
    for: 1m
    labels:
      severity: warning
    annotations:
      summary: "Node Exporter is down"

  - alert: PrometheusTSDBCorruption
    expr: prometheus_tsdb_symbol_table_size_bytes == 0
    for: 5m
    labels:
      severity: critical
    annotations:
      summary: "Prometheus TSDB corruption detected"

  - alert: PrometheusConfigReloadFailed
    expr: prometheus_config_last_reload_successful != 1
    for: 5m
    labels:
      severity: warning
    annotations:
      summary: "Prometheus configuration reload failed"
      description: "Check configuration syntax and restart service"

  - alert: PrometheusDiskSpaceUsage
    expr: (node_filesystem_size_bytes{mountpoint="/var/lib/prometheus"} - node_filesystem_free_bytes{mountpoint="/var/lib/prometheus"}) / node_filesystem_size_bytes{mountpoint="/var/lib/prometheus"} > 0.8
    for: 5m
    labels:
      severity: warning
    annotations:
      summary: "Prometheus disk usage high"
      description: "Prometheus data directory is {{ $value | humanizePercentage }} full"

  - alert: PrometheusMemoryUsage
    expr: (process_resident_memory_bytes{job="prometheus"} / 1024 / 1024 / 1024) > 4
    for: 10m
    labels:
      severity: warning
    annotations:
      summary: "Prometheus high memory usage"
      description: "Prometheus is using {{ $value }}GB of memory"

  - alert: GrafanaDashboardErrors
    expr: increase(grafana_api_dashboard_errors_total[5m]) > 0
    for: 2m
    labels:
      severity: warning
    annotations:
      summary: "Grafana dashboard errors detected"
EOF

curl -X POST http://localhost:9090/-/reload
```

### 2. External Health Checks

```bash
# Create external monitoring script (run from another server)
cat > /usr/local/bin/external-monitoring-check.sh << 'EOF'
#!/bin/bash

PROMETHEUS_URL="https://monitoring.yourdomain.com/prometheus"
GRAFANA_URL="https://monitoring.yourdomain.com/grafana"
ALERT_EMAIL="admin@yourdomain.com"

check_endpoint() {
    local name="$1"
    local url="$2"
    local expected_code="${3:-200}"
    
    local response=$(curl -s -o /dev/null -w "%{http_code}" "$url" --max-time 10)
    
    if [ "$response" != "$expected_code" ]; then
        echo "ALERT: $name returned $response (expected $expected_code)"
        # Send alert email or webhook
        # mail -s "Monitoring Alert: $name Down" "$ALERT_EMAIL" < /dev/null
        return 1
    else
        echo "OK: $name is responding correctly"
        return 0
    fi
}

echo "=== External Monitoring Check $(date) ==="
check_endpoint "Prometheus" "$PROMETHEUS_URL"
check_endpoint "Grafana" "$GRAFANA_URL"
EOF

chmod +x /usr/local/bin/external-monitoring-check.sh
```

## Operational Best Practices

### 1. Change Management

```bash
# Create change management script
cat > /usr/local/bin/monitoring-change-management.sh << 'EOF'
#!/bin/bash

echo "=== Monitoring Stack Change Management ==="
echo "Use this script before making changes to the monitoring stack"
echo

# Pre-change backup
echo "1. Creating pre-change backup..."
/usr/local/bin/monitoring-backup.sh

# Configuration validation
echo "2. Validating current configuration..."
promtool check config /etc/prometheus/prometheus.yml
if [ $? -ne 0 ]; then
    echo "ERROR: Current Prometheus configuration is invalid!"
    exit 1
fi

if [ -f /etc/prometheus/alert_rules.yml ]; then
    promtool check rules /etc/prometheus/alert_rules.yml
    if [ $? -ne 0 ]; then
        echo "ERROR: Current alert rules are invalid!"
        exit 1
    fi
fi

# Service status check
echo "3. Checking service status..."
systemctl is-active --quiet prometheus || {
    echo "ERROR: Prometheus is not running!"
    exit 1
}

systemctl is-active --quiet grafana-server || {
    echo "ERROR: Grafana is not running!"
    exit 1
}

echo "4. System is ready for changes"
echo "Remember to:"
echo "   - Test changes in development first"
echo "   - Validate configuration before applying"
echo "   - Monitor service logs during changes"
echo "   - Have rollback plan ready"
EOF

chmod +x /usr/local/bin/monitoring-change-management.sh
```

### 2. Maintenance Windows

```bash
# Create maintenance mode script
cat > /usr/local/bin/monitoring-maintenance.sh << 'EOF'
#!/bin/bash

MODE="$1"

usage() {
    echo "Usage: $0 {start|stop|status}"
    echo "  start  - Enter maintenance mode"
    echo "  stop   - Exit maintenance mode"
    echo "  status - Check maintenance status"
    exit 1
}

case "$MODE" in
    start)
        echo "Entering maintenance mode..."
        
        # Create maintenance flag
        touch /tmp/monitoring-maintenance
        
        # Optionally pause alerting by stopping Prometheus temporarily
        # systemctl stop prometheus
        
        # Create maintenance page for Nginx
        cat > /var/www/html/maintenance.html << 'HTML'
<!DOCTYPE html>
<html>
<head><title>Maintenance Mode</title></head>
<body>
<h1>Monitoring System Under Maintenance</h1>
<p>The monitoring system is temporarily unavailable for maintenance.</p>
<p>Expected completion: Check back in 30 minutes</p>
</body>
</html>
HTML
        
        echo "Maintenance mode activated"
        ;;
        
    stop)
        echo "Exiting maintenance mode..."
        
        # Remove maintenance flag
        rm -f /tmp/monitoring-maintenance
        
        # Restart services if stopped
        systemctl start prometheus grafana-server
        
        # Remove maintenance page
        rm -f /var/www/html/maintenance.html
        
        echo "Maintenance mode deactivated"
        ;;
        
    status)
        if [ -f /tmp/monitoring-maintenance ]; then
            echo "System is in maintenance mode"
            exit 1
        else
            echo "System is operational"
            exit 0
        fi
        ;;
        
    *)
        usage
        ;;
esac
EOF

chmod +x /usr/local/bin/monitoring-maintenance.sh
```

### 3. Documentation and Runbooks

```bash
# Create operational runbook
mkdir -p /usr/local/share/monitoring-docs

cat > /usr/local/share/monitoring-docs/operational-runbook.md << 'EOF'
# Monitoring Stack Operational Runbook

## Daily Operations

### Health Checks
```bash
# Run comprehensive health check
/usr/local/bin/monitoring-health.sh

# Check disk space
df -h /var/lib/prometheus

# Check recent alerts
curl -s http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | select(.state=="firing")'
```

### Weekly Tasks
- Review backup logs: `cat /var/log/monitoring-backup.log`
- Check system updates: `apt list --upgradable`
- Review alert trends in Grafana
- Validate configuration: `promtool check config /etc/prometheus/prometheus.yml`

### Monthly Tasks
- Review retention policies and adjust if needed
- Update Prometheus and Grafana to latest versions
- Review and rotate SSL certificates
- Test disaster recovery procedures

## Incident Response

### Prometheus Down
1. Check service status: `systemctl status prometheus`
2. Check logs: `journalctl -u prometheus -f`
3. Validate config: `promtool check config /etc/prometheus/prometheus.yml`
4. Restart if needed: `systemctl restart prometheus`

### High Memory Usage
1. Check current usage: `ps aux | grep prometheus`
2. Review retention settings in service file
3. Consider reducing scrape frequency
4. Check for expensive queries in Grafana

### Disk Space Full
1. Check current usage: `du -sh /var/lib/prometheus/*`
2. Clean old data: Reduce retention time
3. Archive old data if needed
4. Add disk space if persistent issue

## Emergency Contacts
- Primary Admin: admin@yourdomain.com
- Secondary Admin: backup@yourdomain.com
- Escalation: manager@yourdomain.com
EOF
```

## Production Deployment Checklist

```bash
cat > /usr/local/share/monitoring-docs/production-checklist.md << 'EOF'
# Production Deployment Checklist

## Security
- [ ] Default passwords changed
- [ ] Authentication enabled for all services
- [ ] TLS/HTTPS configured
- [ ] Firewall rules configured
- [ ] Security headers configured
- [ ] System users secured (no login shells)
- [ ] File permissions verified
- [ ] Security updates enabled

## Performance  
- [ ] Storage retention configured appropriately
- [ ] Recording rules implemented for expensive queries
- [ ] Scrape intervals optimized
- [ ] System limits increased (file descriptors, processes)
- [ ] Kernel parameters tuned
- [ ] Resource monitoring in place

## Reliability
- [ ] Backup strategy implemented and tested
- [ ] Configuration version control setup
- [ ] Disaster recovery plan documented
- [ ] Service monitoring alerts configured
- [ ] External health checks implemented
- [ ] Maintenance procedures documented

## Operations
- [ ] Change management process defined
- [ ] Maintenance mode procedures created
- [ ] Runbooks and documentation complete
- [ ] On-call procedures established
- [ ] Log rotation configured
- [ ] Monitoring of monitoring stack setup

## Testing
- [ ] All services start cleanly
- [ ] Web interfaces accessible via HTTPS
- [ ] Authentication working correctly
- [ ] Alerts firing appropriately
- [ ] Backup and restore tested
- [ ] Disaster recovery tested
- [ ] Performance under load verified
EOF
```

## What We Accomplished

✅ **Security hardening** with authentication, encryption, and firewall protection  
✅ **Performance optimization** through storage tuning and query optimization  
✅ **Backup and disaster recovery** with automated backups and recovery procedures  
✅ **Comprehensive monitoring** of the monitoring infrastructure itself  
✅ **Operational procedures** for change management and maintenance  
✅ **Production readiness** with checklists and documentation  

## Key Production Principles Applied

**Security first:**
- Defense in depth with multiple security layers
- Principle of least privilege for system users
- Regular security updates and patching

**Performance optimization:**
- Resource optimization for cost efficiency
- Query optimization for responsiveness
- Storage optimization for retention vs. space

**Operational excellence:**
- Comprehensive monitoring and alerting
- Automated backup and recovery procedures
- Documentation and runbooks for operations

**Reliability engineering:**
- Disaster recovery planning and testing
- Change management procedures
- Preventive maintenance schedules

## What's Next?

Congratulations! Your monitoring stack is now production-ready. Let's create a quick reference guide for daily operations.

**→ Continue to [Quick Reference](08-quick-reference.md)**

---

## Quick Navigation

- **Previous**: [Troubleshooting](06-troubleshooting.md) - Fix common issues and debug
- **Next**: [Quick Reference](08-quick-reference.md) - Commands, tips, and comparisons
- **Contents**: [README.md](README.md) - Full course outline
- **Reference**: This guide serves as your production operations manual