# Hands-on Exercises: Practical Monitoring

This guide provides practical exercises to deepen your understanding of Prometheus monitoring through real-world scenarios.

## Overview

By the end of this section, you'll have:
- ✅ Created custom application monitoring
- ✅ Set up alerting rules and conditions
- ✅ Built custom Grafana dashboards
- ✅ Monitored log-based metrics (advanced)
- ✅ Real experience with operational monitoring

**Estimated time**: 45-60 minutes

## Prerequisites

Before starting:
- Complete monitoring stack installed and running
- PromQL knowledge from previous section
- SSH access to your server
- Basic understanding of Python (for Exercise 1)

## Exercise 1: Custom Application Monitoring

Let's create a simple web application with built-in Prometheus metrics.

### Install Application Dependencies

```bash
# Install Python3 and pip if not already available
apt-get update
apt-get install -y python3 python3-pip

# Install required Python packages
pip3 install flask prometheus_client
```

### Create a Sample Web Application

```bash
# Create application directory
mkdir -p /opt/monitoring-apps
cd /opt/monitoring-apps

# Create the web application
cat > webapp.py << 'EOF'
from flask import Flask, jsonify, request
from prometheus_client import Counter, Histogram, Gauge, generate_latest, CONTENT_TYPE_LATEST
import time
import random
import threading

app = Flask(__name__)

# Prometheus metrics
REQUEST_COUNT = Counter(
    'webapp_requests_total', 
    'Total HTTP requests', 
    ['method', 'endpoint', 'status']
)

REQUEST_LATENCY = Histogram(
    'webapp_request_duration_seconds', 
    'HTTP request latency in seconds',
    ['endpoint']
)

ACTIVE_USERS = Gauge(
    'webapp_active_users', 
    'Number of active users'
)

BACKGROUND_JOBS = Gauge(
    'webapp_background_jobs_total',
    'Number of background jobs running'
)

# Simulate some background activity
def background_worker():
    while True:
        # Simulate varying active users
        ACTIVE_USERS.set(random.randint(10, 100))
        # Simulate background jobs
        BACKGROUND_JOBS.set(random.randint(0, 5))
        time.sleep(30)

# Start background worker
worker_thread = threading.Thread(target=background_worker, daemon=True)
worker_thread.start()

@app.route('/')
def home():
    REQUEST_COUNT.labels(method='GET', endpoint='/', status='200').inc()
    with REQUEST_LATENCY.labels(endpoint='/').time():
        # Simulate some work
        time.sleep(random.uniform(0.1, 0.5))
        return jsonify({
            'message': 'Hello from Monitoring App!',
            'version': '1.0.0',
            'status': 'healthy'
        })

@app.route('/api/users')
def users():
    REQUEST_COUNT.labels(method='GET', endpoint='/api/users', status='200').inc()
    with REQUEST_LATENCY.labels(endpoint='/api/users').time():
        # Simulate database query
        time.sleep(random.uniform(0.2, 0.8))
        users = [
            {'id': i, 'name': f'User {i}', 'active': random.choice([True, False])}
            for i in range(1, random.randint(5, 20))
        ]
        return jsonify({'users': users, 'count': len(users)})

@app.route('/api/slow')
def slow_endpoint():
    REQUEST_COUNT.labels(method='GET', endpoint='/api/slow', status='200').inc()
    with REQUEST_LATENCY.labels(endpoint='/api/slow').time():
        # Intentionally slow endpoint
        time.sleep(random.uniform(2, 5))
        return jsonify({'message': 'This was slow on purpose'})

@app.route('/api/error')
def error_endpoint():
    if random.random() < 0.3:  # 30% chance of success
        REQUEST_COUNT.labels(method='GET', endpoint='/api/error', status='200').inc()
        return jsonify({'message': 'Success!'})
    else:
        REQUEST_COUNT.labels(method='GET', endpoint='/api/error', status='500').inc()
        return jsonify({'error': 'Something went wrong'}), 500

@app.route('/metrics')
def metrics():
    return generate_latest(), 200, {'Content-Type': CONTENT_TYPE_LATEST}

@app.route('/health')
def health():
    REQUEST_COUNT.labels(method='GET', endpoint='/health', status='200').inc()
    return jsonify({'status': 'healthy', 'timestamp': time.time()})

if __name__ == '__main__':
    print("Starting monitoring web app on port 8080...")
    print("Available endpoints:")
    print("  http://localhost:8080/ - Home page")
    print("  http://localhost:8080/api/users - Users API")
    print("  http://localhost:8080/api/slow - Slow endpoint")
    print("  http://localhost:8080/api/error - Error-prone endpoint")
    print("  http://localhost:8080/metrics - Prometheus metrics")
    print("  http://localhost:8080/health - Health check")
    app.run(host='0.0.0.0', port=8080, debug=False)
EOF
```

### Create Application Service

```bash
# Create systemd service for our app
cat > /etc/systemd/system/webapp.service << 'EOF'
[Unit]
Description=Monitoring Web Application
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/monitoring-apps
ExecStart=/usr/bin/python3 webapp.py
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

# Enable and start the service
systemctl daemon-reload
systemctl enable webapp
systemctl start webapp

# Check it's running
systemctl status webapp --no-pager
```

### Test the Application

```bash
# Test endpoints
curl http://localhost:8080/
curl http://localhost:8080/health
curl http://localhost:8080/metrics | head -20
```

You should see custom metrics like:
```
webapp_requests_total{endpoint="/",method="GET",status="200"} 1.0
webapp_request_duration_seconds_bucket{endpoint="/",le="0.005"} 0.0
webapp_active_users 45.0
```

### Add Application to Prometheus

Edit Prometheus configuration to scrape our new application:

```bash
# Backup current config
cp /etc/prometheus/prometheus.yml /etc/prometheus/prometheus.yml.backup

# Add webapp job to prometheus config
cat >> /etc/prometheus/prometheus.yml << 'EOF'

  - job_name: "webapp"
    static_configs:
      - targets: ["localhost:8080"]
    scrape_interval: 5s
    metrics_path: /metrics
EOF

# Validate config
promtool check config /etc/prometheus/prometheus.yml

# Reload Prometheus configuration
curl -X POST http://localhost:9090/-/reload
```

### Generate Some Traffic

Create a script to generate realistic traffic:

```bash
cat > /opt/monitoring-apps/generate-traffic.sh << 'EOF'
#!/bin/bash
echo "Generating traffic to webapp..."

# Function to make requests in background
generate_requests() {
    while true; do
        # Normal requests
        curl -s http://localhost:8080/ > /dev/null
        sleep $(echo "scale=2; $RANDOM/32767*2" | bc -l)
        
        # API requests
        curl -s http://localhost:8080/api/users > /dev/null
        sleep $(echo "scale=2; $RANDOM/32767*3" | bc -l)
        
        # Occasional slow requests
        if [ $((RANDOM % 10)) -eq 0 ]; then
            curl -s http://localhost:8080/api/slow > /dev/null &
        fi
        
        # Occasional error requests
        if [ $((RANDOM % 5)) -eq 0 ]; then
            curl -s http://localhost:8080/api/error > /dev/null
        fi
        
        # Health checks
        curl -s http://localhost:8080/health > /dev/null
        sleep 1
    done
}

# Start multiple request generators
for i in {1..3}; do
    generate_requests &
done

echo "Traffic generation started (3 concurrent threads)"
echo "Press Ctrl+C to stop"
wait
EOF

chmod +x /opt/monitoring-apps/generate-traffic.sh

# Run traffic generator in background
nohup /opt/monitoring-apps/generate-traffic.sh > /dev/null 2>&1 &
echo "Traffic generation started"
```

### Explore Your Application Metrics

Visit Prometheus at `http://<your-ip>:9090` and try these queries:

```promql
# Request rate per endpoint
rate(webapp_requests_total[1m])

# Request rate by status code
sum by (status) (rate(webapp_requests_total[1m]))

# Average response time
rate(webapp_request_duration_seconds_sum[1m]) / rate(webapp_request_duration_seconds_count[1m])

# 95th percentile response time
histogram_quantile(0.95, rate(webapp_request_duration_seconds_bucket[1m]))

# Error rate percentage
(sum(rate(webapp_requests_total{status="500"}[1m])) / sum(rate(webapp_requests_total[1m]))) * 100

# Current active users
webapp_active_users
```

## Exercise 2: Alerting Rules

Let's create alerting rules to notify us of issues.

### Create Alert Rules File

```bash
# Create alerting rules
cat > /etc/prometheus/alert_rules.yml << 'EOF'
groups:
- name: system-alerts
  rules:
  - alert: HighCPUUsage
    expr: 100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100) > 80
    for: 2m
    labels:
      severity: warning
    annotations:
      summary: "High CPU usage detected"
      description: "CPU usage is above 80% for more than 2 minutes (current: {{ $value }}%)"

  - alert: LowDiskSpace
    expr: (1 - (node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"})) * 100 > 85
    for: 1m
    labels:
      severity: critical
    annotations:
      summary: "Low disk space on root filesystem"
      description: "Disk usage is above 85% on root filesystem (current: {{ $value }}%)"

  - alert: HighMemoryUsage
    expr: (1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100 > 90
    for: 5m
    labels:
      severity: warning
    annotations:
      summary: "High memory usage detected"
      description: "Memory usage is above 90% for more than 5 minutes (current: {{ $value }}%)"

  - alert: ServiceDown
    expr: up == 0
    for: 1m
    labels:
      severity: critical
    annotations:
      summary: "Service {{ $labels.job }} is down"
      description: "Service {{ $labels.job }} on {{ $labels.instance }} has been down for more than 1 minute"

- name: webapp-alerts
  rules:
  - alert: WebAppHighErrorRate
    expr: (sum(rate(webapp_requests_total{status="500"}[5m])) / sum(rate(webapp_requests_total[5m]))) * 100 > 10
    for: 2m
    labels:
      severity: warning
    annotations:
      summary: "Web application high error rate"
      description: "Error rate is above 10% for more than 2 minutes (current: {{ $value }}%)"

  - alert: WebAppSlowResponse
    expr: histogram_quantile(0.95, rate(webapp_request_duration_seconds_bucket[5m])) > 2
    for: 3m
    labels:
      severity: warning
    annotations:
      summary: "Web application slow response times"
      description: "95th percentile response time is above 2 seconds (current: {{ $value }}s)"

  - alert: WebAppDown
    expr: up{job="webapp"} == 0
    for: 30s
    labels:
      severity: critical
    annotations:
      summary: "Web application is down"
      description: "The web application has been unreachable for more than 30 seconds"
EOF
```

### Update Prometheus Configuration

```bash
# Add rules to prometheus config
cat > /etc/prometheus/prometheus.yml << 'EOF'
global:
  scrape_interval: 15s
  evaluation_interval: 15s

rule_files:
  - "alert_rules.yml"

alerting:
  alertmanagers:
    - static_configs:
        - targets:
          # - alertmanager:9093  # Uncomment when you set up Alertmanager

scrape_configs:
  - job_name: "prometheus"
    static_configs:
      - targets: ["localhost:9090"]
      
  - job_name: "node"
    static_configs:
      - targets: ["localhost:9100"]

  - job_name: "webapp"
    static_configs:
      - targets: ["localhost:8080"]
    scrape_interval: 5s
    metrics_path: /metrics
EOF

# Validate and reload
promtool check config /etc/prometheus/prometheus.yml
curl -X POST http://localhost:9090/-/reload
```

### View Alerts in Prometheus

1. **Visit Prometheus**: `http://<your-ip>:9090`
2. **Go to "Alerts" tab** at the top
3. **See your alert rules** and their current status

**Alert states:**
- **Green**: Alert condition not met
- **Yellow (Pending)**: Condition met but not for full duration
- **Red (Firing)**: Alert is active

### Trigger Test Alerts

Let's create some conditions to test our alerts:

```bash
# Create CPU load to trigger HighCPUUsage alert
# WARNING: This will use CPU resources!
echo "Creating CPU load for 3 minutes..."
timeout 180 yes > /dev/null &
timeout 180 yes > /dev/null &

# Check CPU usage
top -n 1 | grep "Cpu(s)"

# Stop webapp to trigger WebAppDown alert
systemctl stop webapp
echo "WebApp stopped - should trigger alert in 30 seconds"

# Wait and check alerts in Prometheus UI
sleep 45

# Restart webapp  
systemctl start webapp
echo "WebApp restarted"

# Clean up CPU load
pkill yes
```

## Exercise 3: Custom Grafana Dashboard

Let's create a custom dashboard for our application.

### Create Application Dashboard

1. **Go to Grafana**: `http://<your-ip>:3000`
2. **Create new dashboard**: "+" → "Dashboard"
3. **Add panels** with these configurations:

#### Panel 1: Request Rate
- **Title**: "Request Rate (req/s)"
- **Query**: `sum(rate(webapp_requests_total[1m]))`
- **Visualization**: Graph
- **Y-Axis unit**: req/sec

#### Panel 2: Response Time Percentiles
- **Title**: "Response Time Percentiles"  
- **Queries**:
  - **50th**: `histogram_quantile(0.50, rate(webapp_request_duration_seconds_bucket[1m]))`
  - **95th**: `histogram_quantile(0.95, rate(webapp_request_duration_seconds_bucket[1m]))`
  - **99th**: `histogram_quantile(0.99, rate(webapp_request_duration_seconds_bucket[1m]))`
- **Visualization**: Graph
- **Y-Axis unit**: seconds

#### Panel 3: Error Rate
- **Title**: "Error Rate (%)"
- **Query**: `(sum(rate(webapp_requests_total{status="500"}[1m])) / sum(rate(webapp_requests_total[1m]))) * 100`
- **Visualization**: Stat
- **Unit**: Percent (0-100)
- **Thresholds**: Green < 1, Yellow < 5, Red >= 5

#### Panel 4: Active Users
- **Title**: "Active Users"
- **Query**: `webapp_active_users`
- **Visualization**: Graph
- **Y-Axis unit**: Users

#### Panel 5: Requests by Endpoint
- **Title**: "Requests by Endpoint"
- **Query**: `sum by (endpoint) (rate(webapp_requests_total[1m]))`
- **Visualization**: Table
- **Transform**: Last (not null)

#### Panel 6: Top Slow Endpoints
- **Title**: "Slowest Endpoints (95th percentile)"
- **Query**: `topk(5, histogram_quantile(0.95, rate(webapp_request_duration_seconds_bucket[1m]) > 0))`
- **Visualization**: Table

### Save Dashboard

1. **Click save icon** (💾) at top
2. **Name**: "Web Application Monitoring"
3. **Save**

## Exercise 4: Log-based Metrics (Advanced)

This exercise shows how to extract metrics from log files.

### Install mtail

```bash
# Download mtail (log-to-metrics processor)
cd /tmp
wget https://github.com/google/mtail/releases/download/v3.0.0-rc50/mtail_3.0.0-rc50_linux_amd64.tar.gz
tar -xzf mtail_*.tar.gz
mv mtail /usr/local/bin/
chmod +x /usr/local/bin/mtail
```

### Create Log File with Pattern

```bash
# Create sample application that writes logs
cat > /opt/monitoring-apps/log-generator.py << 'EOF'
import time
import random
import logging
from datetime import datetime

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s %(levelname)s %(message)s',
    handlers=[
        logging.FileHandler('/var/log/webapp.log'),
        logging.StreamHandler()
    ]
)

logger = logging.getLogger(__name__)

def generate_logs():
    while True:
        # Simulate different log events
        event_type = random.choice(['login', 'logout', 'purchase', 'error', 'warning'])
        user_id = random.randint(1000, 9999)
        
        if event_type == 'login':
            logger.info(f"user_id={user_id} event=login success=true duration=1.2s")
        elif event_type == 'logout':
            logger.info(f"user_id={user_id} event=logout success=true")
        elif event_type == 'purchase':
            amount = random.uniform(10.0, 500.0)
            logger.info(f"user_id={user_id} event=purchase amount=${amount:.2f} success=true")
        elif event_type == 'error':
            error_code = random.choice([500, 404, 403])
            logger.error(f"user_id={user_id} event=error code={error_code} message='Something went wrong'")
        elif event_type == 'warning':
            logger.warning(f"user_id={user_id} event=warning message='Slow database query' duration=5.3s")
        
        # Random delay between log entries
        time.sleep(random.uniform(0.5, 3.0))

if __name__ == '__main__':
    print("Starting log generator...")
    generate_logs()
EOF

# Run log generator in background
nohup python3 /opt/monitoring-apps/log-generator.py > /dev/null 2>&1 &
echo "Log generator started"

# Check logs are being generated
tail -f /var/log/webapp.log
# Press Ctrl+C to exit tail
```

### Create mtail Configuration

```bash
# Create mtail program to extract metrics from logs
cat > /opt/monitoring-apps/webapp-logs.mtail << 'EOF'
# Counter for login events
counter login_total by user_id

# Counter for logout events  
counter logout_total by user_id

# Counter for purchase events and total revenue
counter purchase_total by user_id
counter purchase_revenue_total by user_id

# Counter for errors by error code
counter error_total by error_code

# Histogram for request durations
histogram duration_seconds buckets 0.1, 0.5, 1.0, 2.0, 5.0, 10.0

# Login pattern
/user_id=(?P<user_id>\d+) event=login success=true duration=(?P<duration>[\d.]+)s/ {
    login_total[$user_id]++
    duration_seconds observe $duration
}

# Logout pattern
/user_id=(?P<user_id>\d+) event=logout success=true/ {
    logout_total[$user_id]++
}

# Purchase pattern
/user_id=(?P<user_id>\d+) event=purchase amount=\$(?P<amount>[\d.]+) success=true/ {
    purchase_total[$user_id]++
    purchase_revenue_total[$user_id] += $amount
}

# Error pattern
/user_id=(?P<user_id>\d+) event=error code=(?P<error_code>\d+)/ {
    error_total[$error_code]++
}

# Warning with duration pattern
/user_id=(?P<user_id>\d+) event=warning.*duration=(?P<duration>[\d.]+)s/ {
    duration_seconds observe $duration
}
EOF

# Create mtail service
cat > /etc/systemd/system/mtail.service << 'EOF'
[Unit]
Description=mtail log processor
After=network.target

[Service]
Type=simple
User=root
ExecStart=/usr/local/bin/mtail -progs /opt/monitoring-apps/webapp-logs.mtail -logs /var/log/webapp.log -port 3903
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

# Start mtail
systemctl daemon-reload
systemctl enable mtail
systemctl start mtail
systemctl status mtail --no-pager
```

### Add mtail to Prometheus

```bash
# Add mtail job to prometheus
cat >> /etc/prometheus/prometheus.yml << 'EOF'

  - job_name: "mtail"
    static_configs:
      - targets: ["localhost:3903"]
    scrape_interval: 15s
EOF

# Reload prometheus
promtool check config /etc/prometheus/prometheus.yml
curl -X POST http://localhost:9090/-/reload
```

### Query Log-based Metrics

After a few minutes, try these queries in Prometheus:

```promql
# Login rate
rate(login_total[1m])

# Error rate by error code
rate(error_total[1m])

# Total revenue rate
rate(purchase_revenue_total[1m])

# Duration percentiles from logs
histogram_quantile(0.95, rate(duration_seconds_bucket[1m]))
```

## Exercise 5: Monitoring Multiple Services

Let's simulate monitoring a more complex environment.

### Create Additional Mock Services

```bash
# Create a mock database service
cat > /opt/monitoring-apps/mock-database.py << 'EOF'
from prometheus_client import Counter, Histogram, Gauge, start_http_server
import time
import random
import threading

# Metrics
db_queries_total = Counter('db_queries_total', 'Total database queries', ['query_type', 'status'])
db_query_duration = Histogram('db_query_duration_seconds', 'Query duration', ['query_type'])
db_connections = Gauge('db_connections_active', 'Active database connections')
db_size_bytes = Gauge('db_size_bytes', 'Database size in bytes')

def simulate_database_activity():
    while True:
        # Simulate varying connection count
        db_connections.set(random.randint(5, 50))
        
        # Simulate growing database
        current_size = db_size_bytes._value._value if hasattr(db_size_bytes._value, '_value') else 1000000
        db_size_bytes.set(current_size + random.randint(1000, 10000))
        
        # Simulate queries
        query_types = ['SELECT', 'INSERT', 'UPDATE', 'DELETE']
        for _ in range(random.randint(1, 5)):
            query_type = random.choice(query_types)
            duration = random.uniform(0.01, 2.0)
            status = 'success' if random.random() > 0.05 else 'error'
            
            with db_query_duration.labels(query_type=query_type).time():
                time.sleep(duration)
            
            db_queries_total.labels(query_type=query_type, status=status).inc()
        
        time.sleep(1)

if __name__ == '__main__':
    # Start metrics server
    start_http_server(8081)
    print("Mock database metrics server started on port 8081")
    
    # Start simulation
    worker = threading.Thread(target=simulate_database_activity, daemon=True)
    worker.start()
    
    # Keep main thread alive
    try:
        while True:
            time.sleep(1)
    except KeyboardInterrupt:
        print("Shutting down...")
EOF

# Create a mock cache service
cat > /opt/monitoring-apps/mock-cache.py << 'EOF'
from prometheus_client import Counter, Gauge, start_http_server
import time
import random
import threading

# Metrics
cache_requests_total = Counter('cache_requests_total', 'Total cache requests', ['result'])
cache_size_bytes = Gauge('cache_size_bytes', 'Cache size in bytes')
cache_items = Gauge('cache_items_total', 'Total cache items')

def simulate_cache_activity():
    while True:
        # Simulate cache requests
        for _ in range(random.randint(10, 100)):
            result = 'hit' if random.random() > 0.3 else 'miss'
            cache_requests_total.labels(result=result).inc()
        
        # Simulate cache size changes
        cache_items.set(random.randint(1000, 10000))
        cache_size_bytes.set(random.randint(1024*1024, 1024*1024*100))  # 1MB to 100MB
        
        time.sleep(5)

if __name__ == '__main__':
    start_http_server(8082)
    print("Mock cache metrics server started on port 8082")
    
    worker = threading.Thread(target=simulate_cache_activity, daemon=True)
    worker.start()
    
    try:
        while True:
            time.sleep(1)
    except KeyboardInterrupt:
        print("Shutting down...")
EOF

# Create services
cat > /etc/systemd/system/mock-database.service << 'EOF'
[Unit]
Description=Mock Database Service
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/monitoring-apps
ExecStart=/usr/bin/python3 mock-database.py
Restart=always

[Install]
WantedBy=multi-user.target
EOF

cat > /etc/systemd/system/mock-cache.service << 'EOF'
[Unit]
Description=Mock Cache Service
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/monitoring-apps
ExecStart=/usr/bin/python3 mock-cache.py
Restart=always

[Install]
WantedBy=multi-user.target
EOF

# Start services
systemctl daemon-reload
systemctl enable mock-database mock-cache
systemctl start mock-database mock-cache
systemctl status mock-database mock-cache --no-pager
```

### Add Services to Prometheus

```bash
# Update prometheus config with new services
cat > /etc/prometheus/prometheus.yml << 'EOF'
global:
  scrape_interval: 15s
  evaluation_interval: 15s

rule_files:
  - "alert_rules.yml"

scrape_configs:
  - job_name: "prometheus"
    static_configs:
      - targets: ["localhost:9090"]
      
  - job_name: "node"
    static_configs:
      - targets: ["localhost:9100"]

  - job_name: "webapp"
    static_configs:
      - targets: ["localhost:8080"]
    scrape_interval: 5s

  - job_name: "database"
    static_configs:
      - targets: ["localhost:8081"]
    scrape_interval: 10s

  - job_name: "cache"  
    static_configs:
      - targets: ["localhost:8082"]
    scrape_interval: 10s

  - job_name: "mtail"
    static_configs:
      - targets: ["localhost:3903"]
EOF

promtool check config /etc/prometheus/prometheus.yml
curl -X POST http://localhost:9090/-/reload
```

### Create Service Overview Dashboard

Create a new Grafana dashboard with panels for:

```promql
# Database queries per second
sum by (query_type) (rate(db_queries_total[1m]))

# Database error rate
(sum(rate(db_queries_total{status="error"}[1m])) / sum(rate(db_queries_total[1m]))) * 100

# Cache hit rate
(rate(cache_requests_total{result="hit"}[1m]) / rate(cache_requests_total[1m])) * 100

# Database connections
db_connections_active

# Cache size in MB
cache_size_bytes / 1024 / 1024
```

## What We Accomplished

✅ **Custom application monitoring** with Flask and prometheus_client  
✅ **Comprehensive alerting rules** for system and application metrics  
✅ **Custom Grafana dashboards** with multiple visualization types  
✅ **Log-based metrics** using mtail for structured log processing  
✅ **Multi-service monitoring** simulating a real microservices environment  
✅ **End-to-end monitoring** from metrics collection to visualization and alerting  

## Key Skills Developed

**Application instrumentation:**
- Adding Prometheus metrics to applications
- Different metric types (Counter, Gauge, Histogram)
- Custom labels and dimensions

**Alerting strategies:**
- Threshold-based alerts
- Rate-based alerts  
- Service availability monitoring
- Alert severity levels

**Dashboard design:**
- Metric visualization best practices
- Performance monitoring patterns
- Error rate and latency tracking

**Operational monitoring:**
- Multi-service observability
- Log correlation with metrics
- Real-time system health monitoring

## Cleanup (Optional)

If you want to clean up the exercise services:

```bash
# Stop exercise services
systemctl stop webapp mock-database mock-cache mtail

# Stop traffic generation
pkill -f generate-traffic.sh
pkill -f log-generator.py

# Disable services (optional)
# systemctl disable webapp mock-database mock-cache mtail
```

## What's Next?

Now that you have hands-on experience with monitoring, let's learn how to troubleshoot issues when things go wrong!

**→ Continue to [Troubleshooting](06-troubleshooting.md)**

---

## Quick Navigation

- **Previous**: [First Queries](04-first-queries.md) - Learn PromQL and explore metrics
- **Next**: [Troubleshooting](06-troubleshooting.md) - Fix common issues and debug
- **Contents**: [README.md](README.md) - Full course outline
- **Reference**: [Quick Reference](08-quick-reference.md) - Commands and tips