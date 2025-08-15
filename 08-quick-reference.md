# Quick Reference: Commands, Tips, and Comparisons

This guide provides quick access to essential commands, PromQL patterns, troubleshooting tips, and decision-making references for your daily monitoring operations.

## Essential Commands

### Service Management

```bash
# Check service status
systemctl status prometheus node_exporter grafana-server
systemctl is-active prometheus node_exporter grafana-server

# Start/stop/restart services
systemctl start prometheus
systemctl stop grafana-server
systemctl restart node_exporter

# Enable/disable services (boot startup)
systemctl enable prometheus
systemctl disable grafana-server

# View real-time logs
journalctl -u prometheus -f --no-pager
journalctl -u grafana-server -f --no-pager

# View recent logs with timestamps
journalctl -u prometheus --since "10 minutes ago"
journalctl -u prometheus --since "1 hour ago" --until "30 minutes ago"

# Filter logs for errors
journalctl -u prometheus | grep -i error
journalctl -u grafana-server --since "1 day ago" | grep -i failed
```

### Configuration Management

```bash
# Validate Prometheus configuration
promtool check config /etc/prometheus/prometheus.yml

# Validate alert rules
promtool check rules /etc/prometheus/alert_rules.yml

# Reload Prometheus configuration (hot reload)
curl -X POST http://localhost:9090/-/reload

# Test query locally
promtool query instant http://localhost:9090 'up'

# Query range data
promtool query range http://localhost:9090 'up' \
  --start=2023-06-01T00:00:00Z \
  --end=2023-06-01T01:00:00Z \
  --step=5m
```

### Network and Connectivity

```bash
# Check listening ports
ss -tlnp | grep -E ':(9090|9100|3000)\s'
netstat -tlnp | grep -E ':(9090|9100|3000)\s'

# Test endpoints locally
curl -I http://localhost:9090/    # Prometheus
curl -I http://localhost:9100/    # Node Exporter  
curl -I http://localhost:3000/    # Grafana

# Test with authentication
curl -u username:password http://localhost:9090/api/v1/targets

# Check target connectivity
curl http://localhost:9100/metrics | head -10

# Test external access
curl -I http://your-server-ip:9090/
```

### System Diagnostics

```bash
# Quick health check
/usr/local/bin/monitoring-health.sh

# Check disk space
df -h /var/lib/prometheus
df -h /var/lib/grafana
du -sh /var/lib/prometheus/*

# Check memory usage
free -h
ps aux | grep -E '(prometheus|grafana)' | grep -v grep

# Check process details
pgrep -fl prometheus
pgrep -fl grafana

# Check system load
uptime
top -n 1
```

## PromQL Quick Reference

### Basic Syntax

```promql
# Metric selection
metric_name                           # All series for metric
metric_name{label="value"}           # Filter by label
metric_name{label!="value"}          # Exclude label value
metric_name{label=~"regex"}          # Regex match
metric_name{label!~"regex"}          # Regex exclude

# Examples
up                                   # All targets status
up{job="prometheus"}                 # Only Prometheus target
node_cpu_seconds_total{mode="idle"}  # Only idle CPU time
node_filesystem_avail_bytes{mountpoint="/"}  # Root filesystem
```

### Essential System Metrics

```promql
# CPU Usage (percentage)
100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)

# CPU by mode
rate(node_cpu_seconds_total[5m]) * 100

# Memory usage (percentage)  
(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100

# Memory available (GB)
node_memory_MemAvailable_bytes / 1024 / 1024 / 1024

# Disk usage (percentage)
(1 - (node_filesystem_avail_bytes / node_filesystem_size_bytes)) * 100

# Disk free space (GB)
node_filesystem_avail_bytes{mountpoint="/"} / 1024 / 1024 / 1024

# Network I/O (bytes per second)
rate(node_network_receive_bytes_total[5m])
rate(node_network_transmit_bytes_total[5m])

# System load
node_load1    # 1 minute load average
node_load5    # 5 minute load average
node_load15   # 15 minute load average
```

### Rate and Aggregation Functions

```promql
# Rate functions
rate(counter_metric[5m])              # Per-second rate over 5 minutes
irate(counter_metric[5m])             # Instantaneous rate
increase(counter_metric[1h])          # Total increase over 1 hour

# Aggregation functions
sum(metric)                           # Sum all values
avg(metric)                           # Average all values
max(metric)                           # Maximum value
min(metric)                           # Minimum value
count(metric)                         # Count of series

# Aggregation with grouping
sum by (label) (metric)               # Sum grouped by label
avg by (instance) (metric)            # Average per instance
max by (job) (metric)                 # Max per job

# Examples
sum by (mode) (rate(node_cpu_seconds_total[5m]))  # CPU time by mode
avg by (device) (rate(node_network_receive_bytes_total[5m]))  # Network by device
```

### Time Ranges and Offsets

```promql
# Time range selectors
metric[5m]    # Last 5 minutes
metric[1h]    # Last 1 hour  
metric[1d]    # Last 1 day
metric[1w]    # Last 1 week

# Offset modifier
metric offset 1h              # 1 hour ago
metric[5m] offset 1d          # 5 minute range, 1 day ago

# Examples
# Current vs 1 hour ago
rate(http_requests_total[5m]) - rate(http_requests_total[5m] offset 1h)

# Day-over-day comparison
node_memory_MemAvailable_bytes - node_memory_MemAvailable_bytes offset 1d
```

### Advanced Functions

```promql
# Mathematical operations
metric1 + metric2             # Addition
metric1 - metric2             # Subtraction  
metric1 * metric2             # Multiplication
metric1 / metric2             # Division
metric1 % metric2             # Modulo

# Comparison operations
metric > 80                   # Greater than
metric <= 50                  # Less than or equal
metric == 1                   # Equal to
metric != 0                   # Not equal to

# Logical operations
metric1 and metric2           # Intersection
metric1 or metric2            # Union
metric1 unless metric2        # Complement

# Useful functions
abs(metric)                   # Absolute value
round(metric)                 # Round to nearest integer
ceil(metric)                  # Round up
floor(metric)                 # Round down
sqrt(metric)                  # Square root

# Sorting and limiting
topk(5, metric)               # Top 5 values
bottomk(3, metric)            # Bottom 3 values
sort(metric)                  # Sort ascending
sort_desc(metric)             # Sort descending

# Examples
topk(5, rate(http_requests_total[5m]))                    # Top 5 request rates
bottomk(3, node_filesystem_avail_bytes / 1024/1024/1024) # 3 lowest disk space
```

### Histogram and Quantiles

```promql
# Histogram metrics (automatically created)
histogram_quantile(0.95, rate(http_request_duration_seconds_bucket[5m]))  # 95th percentile
histogram_quantile(0.50, rate(http_request_duration_seconds_bucket[5m]))  # Median
histogram_quantile(0.99, rate(http_request_duration_seconds_bucket[5m]))  # 99th percentile

# Average from histogram
rate(http_request_duration_seconds_sum[5m]) / rate(http_request_duration_seconds_count[5m])

# Request rate from histogram
rate(http_request_duration_seconds_count[5m])
```

## Grafana Dashboard Patterns

### Common Panel Configurations

**Single Stat Panel (Current Value):**
- Query: `up{job="prometheus"}`
- Visualization: Stat
- Unit: None
- Display: Value

**Time Series Graph:**
- Query: `rate(http_requests_total[5m])`
- Visualization: Time series
- Unit: req/sec
- Legend: `{{instance}}`

**Percentage Panel:**
- Query: `(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100`
- Visualization: Stat
- Unit: Percent (0-100)
- Thresholds: 0=Green, 80=Yellow, 90=Red

### Dashboard Variables

```bash
# Instance variable (query)
label_values(up, instance)

# Job variable (query)  
label_values(up, job)

# Custom interval variable
$__interval, $__interval_ms

# Usage in queries
rate(metric{instance="$instance"}[$__interval])
sum by (job) (metric{job=~"$job"})
```

### Popular Dashboard IDs

```bash
# Node Exporter dashboards
1860    # Node Exporter Full (most comprehensive)
11074   # Node Exporter for Prometheus Dashboard  
405     # Node Exporter Server Metrics

# Prometheus dashboards
3662    # Prometheus 2.0 Stats
6014    # Prometheus Simple Overview

# Application dashboards  
7362    # MySQL Overview
893     # Apache Overview
4271    # Redis Overview
6417    # HAProxy Overview
```

## Troubleshooting Quick Fixes

### Service Won't Start

```bash
# Check user exists
id prometheus

# Create missing user
useradd --no-create-home --shell /usr/sbin/nologin prometheus

# Fix permissions
chown -R prometheus:prometheus /etc/prometheus /var/lib/prometheus
chown prometheus:prometheus /usr/local/bin/prometheus

# Check binary exists and is executable
ls -la /usr/local/bin/prometheus
chmod +x /usr/local/bin/prometheus

# Validate configuration
promtool check config /etc/prometheus/prometheus.yml

# Check port availability
ss -tlnp | grep :9090
```

### Configuration Issues

```bash
# YAML syntax error
promtool check config /etc/prometheus/prometheus.yml

# Indentation problems (YAML is sensitive)
cat -A /etc/prometheus/prometheus.yml  # Shows tabs/spaces

# Missing quotes in YAML
grep -n ":" /etc/prometheus/prometheus.yml

# Reload after fixing
curl -X POST http://localhost:9090/-/reload
```

### Network Problems

```bash
# Service only listening on localhost
ss -tlnp | grep 127.0.0.1:9090  # Bad - only local
ss -tlnp | grep 0.0.0.0:9090    # Good - all interfaces

# Check firewall
ufw status
iptables -L INPUT

# Test connectivity
telnet localhost 9090
nc -zv localhost 9090
```

### Data Issues

```bash
# No data in graphs
# Check targets: http://your-ip:9090/targets
# All should show "UP"

# Missing metrics
curl http://localhost:9100/metrics | grep metric_name

# Time synchronization
timedatectl status
# If wrong timezone: timedatectl set-timezone UTC

# Disk space
df -h /var/lib/prometheus
# If full: reduce retention or clean old data
```

## Security Checklist

### Production Security Essentials

```bash
# ✓ Change default passwords
grafana-cli admin reset-admin-password new-secure-password

# ✓ Enable authentication
# Add to prometheus.service: --web.config.file=/etc/prometheus/web-config.yml

# ✓ Use HTTPS/TLS  
# Set up reverse proxy with SSL certificates

# ✓ Firewall configuration
ufw deny 9090  # Block direct access
ufw deny 3000  # Block direct access
ufw allow 443  # Allow HTTPS

# ✓ File permissions
find /etc/prometheus -type f -exec chmod 640 {} \;
find /etc/prometheus -type d -exec chmod 750 {} \;

# ✓ Disable unused services
systemctl disable apache2  # If not needed
systemctl disable nginx    # If not using reverse proxy

# ✓ Regular updates
apt update && apt upgrade -y
```

## Performance Optimization Tips

### Storage Optimization

```bash
# Reduce retention time
# In prometheus.service: --storage.tsdb.retention.time=30d

# Add size limit
# In prometheus.service: --storage.tsdb.retention.size=20GB

# Enable compression
# In prometheus.service: --storage.tsdb.wal-compression

# Check current usage
du -sh /var/lib/prometheus/*
promtool tsdb analyze /var/lib/prometheus/
```

### Query Optimization

```bash
# Bad: Too wide time range
rate(metric[1h])

# Good: Appropriate time range
rate(metric[5m])

# Bad: High cardinality grouping
sum by (instance, path, method, status) (metric)

# Good: Lower cardinality
sum by (status) (metric)

# Use recording rules for expensive queries
# Create rules in /etc/prometheus/recording_rules.yml
```

### Scrape Optimization

```bash
# Reduce scrape frequency for less critical metrics
scrape_interval: 60s  # Instead of 15s

# Drop unnecessary metrics
metric_relabel_configs:
  - source_labels: [__name__]
    regex: 'unwanted_metric.*'
    action: drop

# Limit scrape timeout
scrape_timeout: 10s
```

## Backup and Recovery

### Essential Backup Commands

```bash
# Run full backup
/usr/local/bin/monitoring-backup.sh

# Manual configuration backup
tar -czf prometheus-config-$(date +%Y%m%d).tar.gz -C / etc/prometheus

# Manual data backup (stop service first)
systemctl stop prometheus
tar -czf prometheus-data-$(date +%Y%m%d).tar.gz -C / var/lib/prometheus
systemctl start prometheus

# List backups
ls -lh /backup/monitoring/

# Restore configuration
tar -xzf prometheus-config-YYYYMMDD.tar.gz -C /
chown -R prometheus:prometheus /etc/prometheus
systemctl restart prometheus
```

## Native vs Docker Comparison

| Aspect | Native Installation | Docker Installation |
|--------|-------------------|-------------------|
| **Learning Value** | Better: See internals clearly | Limitation: Abstracted components |
| **Performance** | Better: Direct system access | Limitation: Container overhead |
| **Security** | Better: Fine-grained control | Limitation: Container complexity |
| **Debugging** | Better: Direct log access | Limitation: Container layers |
| **Updates** | Limitation: Manual process | Better: Image updates |
| **Scaling** | Limitation: Manual configuration | Better: Orchestration tools |
| **Resource Usage** | Better: Lower overhead | Limitation: Additional runtime |
| **Backup** | Limitation: Multiple directories | Better: Volume snapshots |

### When to Choose Native

- **Learning environments** - Better understanding
- **Long-term deployments** - Stable, dedicated servers  
- **Performance critical** - Maximum efficiency needed
- **Custom configurations** - Fine-tuned setups
- **Legacy environments** - No container infrastructure

### When to Choose Docker

- **Development/testing** - Quick setup/teardown
- **Microservices** - Already containerized
- **Cloud native** - Kubernetes deployments
- **Version testing** - Easy image switching
- **CI/CD pipelines** - Automated deployments

## Common Alerting Patterns

### Essential Alerts

```yaml
# Service availability
- alert: ServiceDown
  expr: up == 0
  for: 1m

# High resource usage
- alert: HighCPU
  expr: 100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100) > 80
  for: 5m

# Disk space
- alert: LowDiskSpace  
  expr: (1 - (node_filesystem_avail_bytes / node_filesystem_size_bytes)) * 100 > 85
  for: 2m

# Error rate
- alert: HighErrorRate
  expr: (rate(http_requests_total{status=~"5.."}[5m]) / rate(http_requests_total[5m])) * 100 > 5
  for: 3m
```

### Alert Severity Levels

```bash
# Critical - Immediate response required
severity: critical
# Service completely down, data loss, security breach

# Warning - Response within hours  
severity: warning  
# Degraded performance, approaching limits

# Info - Response within days
severity: info
# Maintenance reminders, non-urgent issues
```

## Useful External Tools

### Monitoring Tools Integration

```bash
# Export metrics to external systems
# InfluxDB: Use remote write
# CloudWatch: Use cloudwatch-exporter
# DataDog: Use datadog-agent

# Prometheus exporters for other services
# MySQL: mysqld_exporter
# PostgreSQL: postgres_exporter  
# Redis: redis_exporter
# Apache: apache_exporter
# Nginx: nginx-prometheus-exporter
```

### Development Tools

```bash
# PromQL testing
promtool query instant http://localhost:9090 'your_query'

# Load testing
# Use hey, wrk, or ab to generate load for testing

# Metric generation
# Use prometheus_client libraries in your applications

# Dashboard as code
# Use Grafana provisioning or Terraform
```

## Daily Operations Checklist

### Morning Checks

```bash
# ✓ Run health check
/usr/local/bin/monitoring-health.sh

# ✓ Check overnight alerts
curl -s http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | select(.state=="firing")'

# ✓ Review disk space
df -h /var/lib/prometheus

# ✓ Check service status
systemctl is-active prometheus node_exporter grafana-server
```

### Weekly Reviews

```bash
# ✓ Review backup logs
tail -50 /var/log/monitoring-backup.log

# ✓ Check for system updates
apt list --upgradable

# ✓ Review alert trends
# Check Grafana dashboards for patterns

# ✓ Validate configurations
promtool check config /etc/prometheus/prometheus.yml
```

### Monthly Tasks

```bash
# ✓ Update software versions
# Check for Prometheus, Grafana updates

# ✓ Review retention policies
# Adjust based on disk usage trends

# ✓ Test disaster recovery
# Restore from backup to test system

# ✓ Security review
# Check for new CVEs, update passwords
```

## Emergency Response

### Service Recovery

```bash
# Quick service restart
systemctl restart prometheus grafana-server

# Reset to working configuration
cp /etc/prometheus/prometheus.yml.backup /etc/prometheus/prometheus.yml
systemctl restart prometheus

# Emergency data cleanup (last resort)
systemctl stop prometheus
rm -rf /var/lib/prometheus/data/
systemctl start prometheus
```

### Contact Information Template

```bash
# Create /usr/local/share/emergency-contacts.txt
Primary Admin: admin@company.com, +1-555-0101
Secondary Admin: backup@company.com, +1-555-0102  
Manager: manager@company.com, +1-555-0103
Vendor Support: prometheus-support@vendor.com
Documentation: https://internal-wiki.company.com/monitoring
```

## Key Learning Resources

### Official Documentation

- [Prometheus Documentation](https://prometheus.io/docs/)
- [PromQL Guide](https://prometheus.io/docs/prometheus/latest/querying/basics/)
- [Grafana Documentation](https://grafana.com/docs/)
- [Node Exporter Guide](https://github.com/prometheus/node_exporter)

### Community Resources

- [Awesome Prometheus](https://github.com/roaldnefs/awesome-prometheus)
- [PromQL Examples](https://github.com/infinityworks/prometheus-example-queries)
- [Grafana Dashboards](https://grafana.com/grafana/dashboards/)
- [Prometheus Best Practices](https://prometheus.io/docs/practices/)

### Training and Certification

- Prometheus Certified Associate (PCA)
- CNCF Training Courses
- Linux Foundation Monitoring courses
- Grafana Labs Training

---

## Congratulations!

You've completed the Prometheus Labs learning journey! You now have:

- **Comprehensive monitoring knowledge** from basics to production  
- **Hands-on experience** with real-world scenarios  
- **Troubleshooting skills** for operational challenges  
- **Production-ready setup** with security and performance optimization  
- **Reference materials** for ongoing operations  

## What's Next?

- **Explore advanced topics**: Federation, remote storage, custom exporters
- **Build more complex dashboards**: Multi-tenancy, complex business metrics
- **Integrate with other tools**: Alertmanager, service mesh monitoring
- **Share your knowledge**: Help others learn monitoring best practices

---

## Quick Navigation

- **Previous**: [Production Ready](07-production-ready.md) - Security and performance optimization
- **Contents**: [README.md](README.md) - Full course outline
- **Start Over**: [Getting Started](01-getting-started.md) - Begin the journey again