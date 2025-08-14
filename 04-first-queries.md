# First Queries: Learning PromQL

This guide introduces you to PromQL (Prometheus Query Language) - the powerful language for extracting insights from your metrics data.

## Overview

By the end of this section, you'll understand:
- ✅ How to write basic PromQL queries
- ✅ Essential system metrics and their meanings
- ✅ Functions for calculating rates and aggregations
- ✅ Time series data concepts
- ✅ How to explore data in both Prometheus and Grafana

**Estimated time**: 20-25 minutes

## Prerequisites

Before starting:
- Prometheus, Node Exporter, and Grafana installed and running
- Access to Prometheus web UI at `http://<your-ip>:9090`
- Some data already collected (wait 2-3 minutes after installation)

## Getting Started with PromQL

### Access the Query Interface

1. **Open Prometheus**: `http://<your-droplet-ip>:9090`
2. **Click "Graph" tab** at the top
3. **Query box**: This is where you'll enter PromQL expressions

### Your First Query

Let's start simple. In the query box, type:

```promql
up
```

**Click "Execute"** and you should see:
```
up{instance="localhost:9090", job="prometheus"} 1
up{instance="localhost:9100", job="node"} 1
```

**What this shows:**
- `up` = metric name (target availability)
- `{...}` = labels (metadata about the metric)
- `1` = value (1 = up, 0 = down)

## Understanding Time Series Data

### What is a Time Series?

A time series is a sequence of data points over time:
```
metric_name{label1="value1", label2="value2"} value timestamp
```

**Example:**
```
node_cpu_seconds_total{cpu="0", mode="idle"} 12345.67 1623456789
```

**Components:**
- **Metric name**: `node_cpu_seconds_total`
- **Labels**: `{cpu="0", mode="idle"}` 
- **Value**: `12345.67` (seconds)
- **Timestamp**: `1623456789` (Unix timestamp)

### Labels and Filtering

Labels help you slice and filter data:

```promql
# All CPU metrics
node_cpu_seconds_total

# Only CPU 0
node_cpu_seconds_total{cpu="0"}

# Only idle time
node_cpu_seconds_total{mode="idle"}

# CPU 0 idle time specifically
node_cpu_seconds_total{cpu="0", mode="idle"}
```

Try these queries in Prometheus to see the differences!

## Essential System Metrics

Let's explore the key metrics Node Exporter provides:

### CPU Metrics

**Raw CPU seconds (counter that always increases):**
```promql
node_cpu_seconds_total
```

**CPU modes available:**
- `idle` - Not doing any work
- `user` - Running user processes  
- `system` - Running kernel processes
- `iowait` - Waiting for disk I/O
- `irq` - Handling hardware interrupts

### Memory Metrics

**Total memory in bytes:**
```promql
node_memory_MemTotal_bytes
```

**Available memory (free + cache that can be freed):**
```promql
node_memory_MemAvailable_bytes
```

**Memory breakdown:**
```promql
node_memory_MemFree_bytes    # Completely unused
node_memory_Buffers_bytes    # Disk cache buffers
node_memory_Cached_bytes     # Page cache
```

### Disk Metrics

**Filesystem size:**
```promql
node_filesystem_size_bytes
```

**Available space:**
```promql
node_filesystem_avail_bytes
```

**Filter by mount point:**
```promql
node_filesystem_avail_bytes{mountpoint="/"}
```

### Network Metrics

**Bytes received:**
```promql
node_network_receive_bytes_total
```

**Bytes transmitted:**
```promql  
node_network_transmit_bytes_total
```

## Working with Rates and Calculations

### The Problem with Counters

Many metrics are **counters** - they always increase:
```promql
node_cpu_seconds_total{cpu="0", mode="user"}
```

This shows total seconds since boot, not current usage rate!

### Using rate() Function

To get per-second rates:
```promql
rate(node_cpu_seconds_total{cpu="0", mode="user"}[5m])
```

**What this means:**
- `rate()` - Calculate per-second rate
- `[5m]` - Over the last 5 minutes
- Result: user CPU seconds per second = percentage as decimal

### Practical CPU Usage Calculation

**CPU usage percentage for all cores:**
```promql
100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)
```

**Breaking it down:**
1. `rate(node_cpu_seconds_total{mode="idle"}[5m])` - Idle rate per CPU
2. `avg()` - Average across all CPUs  
3. `* 100` - Convert to percentage
4. `100 -` - Invert to get usage (not idle)

Try this query - it shows your current CPU usage!

### Memory Usage Percentage

```promql
(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100
```

**Breaking it down:**
1. `node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes` - Available ratio
2. `1 -` - Invert to get used ratio
3. `* 100` - Convert to percentage

### Disk Usage Percentage

```promql
(1 - (node_filesystem_avail_bytes / node_filesystem_size_bytes)) * 100
```

Filter for root filesystem:
```promql
(1 - (node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"})) * 100
```

### Network Rate (Bytes per Second)

**Receive rate:**
```promql
rate(node_network_receive_bytes_total[5m])
```

**Transmit rate:**
```promql
rate(node_network_transmit_bytes_total[5m])
```

## Essential PromQL Functions

### Rate Functions

```promql
# Per-second average over time range
rate(counter_metric[5m])

# Instantaneous rate (between last two points)
irate(counter_metric[5m])
```

**When to use:**
- `rate()` - Smoothed rate, better for alerting
- `irate()` - More responsive, better for graphs

### Aggregation Functions

```promql
# Average across all series
avg(node_cpu_seconds_total)

# Sum all series together  
sum(node_cpu_seconds_total)

# Maximum value
max(node_memory_MemTotal_bytes)

# Minimum value
min(node_filesystem_avail_bytes)
```

### Aggregation with Grouping

```promql
# Average CPU usage by mode
avg by (mode) (rate(node_cpu_seconds_total[5m]))

# Total network bytes by device
sum by (device) (rate(node_network_receive_bytes_total[5m]))
```

### Math Operations

```promql
# Addition
node_memory_MemTotal_bytes + node_memory_SwapTotal_bytes

# Subtraction  
node_memory_MemTotal_bytes - node_memory_MemAvailable_bytes

# Division (percentage)
(node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes) * 100

# Multiplication
rate(node_cpu_seconds_total[5m]) * 100
```

## Time Ranges and Offsets

### Time Range Syntax

```promql
# Last 5 minutes
metric_name[5m]

# Last 1 hour
metric_name[1h] 

# Last 24 hours
metric_name[1d]

# Last week
metric_name[7d]
```

### Comparing to Previous Periods

```promql
# Current CPU usage
100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)

# CPU usage 1 hour ago
100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[5m] offset 1h)) * 100)
```

## Practical Queries to Try

Copy and paste these into Prometheus:

### System Load Average

```promql
node_load1
node_load5  
node_load15
```

### Memory Available in GB

```promql
node_memory_MemAvailable_bytes / 1024 / 1024 / 1024
```

### Free Disk Space in GB

```promql
node_filesystem_avail_bytes{mountpoint="/"} / 1024 / 1024 / 1024
```

### Top Network Interfaces by Traffic

```promql
# Top 5 by received bytes per second
topk(5, rate(node_network_receive_bytes_total[5m]))
```

### Check if Services are Up

```promql
# All targets status
up

# Only Prometheus itself
up{job="prometheus"}

# Only Node Exporter  
up{job="node"}
```

## Using the Graph View

### Switching Between Table and Graph

1. **Table view**: Shows current values
2. **Graph view**: Shows values over time

Click the "Graph" tab to see time series charts.

### Time Range Controls

- **Range selector**: 1h, 6h, 1d, etc.
- **Resolution**: How many data points to show
- **End time**: Default is "now", can be changed

### Multiple Queries

Add multiple queries to compare:
1. **Query 1**: `rate(node_network_receive_bytes_total[5m])`
2. **Click "+ Add Query"**
3. **Query 2**: `rate(node_network_transmit_bytes_total[5m])`

Both will show on the same graph with different colors.

## Common Patterns and Tricks

### Converting Bytes to Human Readable

```promql
# Bytes to GB
metric_bytes / 1024 / 1024 / 1024

# Bytes to MB
metric_bytes / 1024 / 1024
```

### Filtering Out Unwanted Data

```promql
# Exclude loopback interface
rate(node_network_receive_bytes_total{device!="lo"}[5m])

# Only mounted filesystems (exclude tmpfs)
node_filesystem_avail_bytes{fstype!="tmpfs"}
```

### Boolean Logic

```promql
# CPU usage above 80%
(100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)) > 80

# Memory usage above 90% 
((1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100) > 90
```

## Understanding Prometheus Internal Metrics

Prometheus also monitors itself:

### Query Performance

```promql
# Queries per second
rate(prometheus_engine_queries_total[5m])

# Query duration
prometheus_engine_query_duration_seconds
```

### Storage Metrics

```promql
# Samples ingested per second
rate(prometheus_tsdb_head_samples_appended_total[5m])

# Database size
prometheus_tsdb_head_series
```

### Configuration Status

```promql
# Last successful config reload
prometheus_config_last_reload_successful

# Config reload time
prometheus_config_last_reload_success_timestamp_seconds
```

## Practice Exercises

Try building these queries yourself:

1. **Network usage in MB/s**
2. **Percentage of disk used on root filesystem** 
3. **Average CPU usage over last hour**
4. **Memory usage 24 hours ago vs now**
5. **List all filesystem mount points**

**Solutions:**
```promql
# 1. Network in MB/s
rate(node_network_receive_bytes_total[5m]) / 1024 / 1024

# 2. Disk usage percentage  
(1 - (node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"})) * 100

# 3. Avg CPU last hour
avg_over_time((100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100))[1h:5m])

# 4. Memory comparison
# Current:
(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100
# 24h ago:
(1 - (node_memory_MemAvailable_bytes offset 1d / node_memory_MemTotal_bytes offset 1d)) * 100

# 5. Mount points
group by (mountpoint) (node_filesystem_size_bytes)
```

## Using Queries in Grafana

### Create Custom Panels

1. **Go to Grafana** dashboard
2. **Add Panel** → "Add new panel"
3. **Enter PromQL query** in the query box
4. **Choose visualization** type (Graph, Stat, Table, etc.)
5. **Customize** title, units, thresholds

### Example Panel: Current CPU Usage

**Query:**
```promql
100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)
```

**Settings:**
- **Visualization**: Stat
- **Unit**: Percent (0-100)
- **Title**: "Current CPU Usage"

## What We Learned

✅ **PromQL basics**: Metric names, labels, values  
✅ **Essential metrics**: CPU, memory, disk, network  
✅ **Rate calculations**: Converting counters to useful rates  
✅ **Aggregation functions**: avg, sum, max, min  
✅ **Time ranges**: [5m], [1h], [1d] syntax  
✅ **Practical queries**: Real monitoring calculations  
✅ **Grafana integration**: Using queries in dashboards  

## Understanding Your Data

**Key concepts mastered:**
- **Counter vs Gauge**: Counters always increase, gauges can go up/down
- **Rate functions**: Essential for meaningful counter analysis
- **Labels**: How to filter and group time series
- **Time ranges**: Controlling analysis windows
- **Aggregation**: Combining multiple series

## What's Next?

Now that you understand PromQL fundamentals, let's put this knowledge to work with practical exercises!

**→ Continue to [Hands-on Exercises](05-hands-on-exercises.md)**

---

## Quick Navigation

- **Previous**: [Grafana Setup](03-grafana-setup.md) - Install Grafana for visualizations
- **Next**: [Hands-on Exercises](05-hands-on-exercises.md) - Practical monitoring scenarios
- **Contents**: [README.md](README.md) - Full course outline  
- **Reference**: [Quick Reference](08-quick-reference.md) - PromQL cheat sheet