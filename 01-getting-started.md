# Getting Started with Prometheus Labs

Welcome to the Prometheus Labs learning environment! This guide will help you set up a complete monitoring stack from scratch using native installations on Ubuntu 22.04.

## What You'll Learn

This comprehensive course will teach you:

- **Prometheus**: A time-series database that collects and stores metrics from your systems
- **Node Exporter**: A Prometheus exporter that provides hardware and OS metrics (CPU, memory, disk, network)
- **Grafana**: A visualization platform for creating dashboards and exploring your monitoring data
- **Native installation**: Understanding how these tools work without Docker abstractions
- **systemd integration**: How to properly run monitoring services on Linux
- **PromQL**: Prometheus Query Language for extracting insights from metrics
- **Basic monitoring setup**: Query metrics, create alerts, and visualize data
- **Production readiness**: Security, performance, and operational best practices

### Architecture Overview

Here's what we'll build together:

```
[Your Server] → [Node Exporter:9100] → [Prometheus:9090] → [Grafana:3000] → [You]
                        ↑                      ↑              ↓
                   Exports metrics      Stores & queries   Visualizes
```

**What each component does:**
- **Node Exporter**: Runs on your server, exposes system metrics via HTTP endpoint
- **Prometheus**: Scrapes metrics from Node Exporter, stores them, provides query interface  
- **Grafana**: Connects to Prometheus, creates dashboards and visualizations

### Learning Path

This course is structured as a progressive learning journey:

1. **[Getting Started](01-getting-started.md)** ← You are here
2. **[Basic Installation](02-basic-installation.md)** - Install Prometheus and Node Exporter
3. **[Grafana Setup](03-grafana-setup.md)** - Install and configure Grafana
4. **[First Queries](04-first-queries.md)** - Learn PromQL and explore metrics
5. **[Hands-on Exercises](05-hands-on-exercises.md)** - Practical monitoring scenarios
6. **[Troubleshooting](06-troubleshooting.md)** - Fix common issues and debug
7. **[Production Ready](07-production-ready.md)** - Security, performance, scaling
8. **[Quick Reference](08-quick-reference.md)** - Commands, tips, and comparisons

## Prerequisites

Before we begin, ensure you have:

### Infrastructure Requirements
- **DigitalOcean Droplet**: Provisioned via Terraform (from our setup)
- **Operating System**: Ubuntu 22.04 LTS
- **Memory**: Minimum 4GB RAM (for comfortable learning)
- **CPU**: 2+ cores (AMD preferred)
- **Storage**: At least 20GB available disk space
- **Network**: Firewall configured to allow your IP only

### Access Requirements
- **SSH Key**: Private key at `/Users/webmaster/.ssh/addskills/addskills-mba`
- **SSH Access**: Root access to your droplet
- **Internet Connection**: For downloading packages and accessing web interfaces

### Your Environment
The Terraform configuration has already set up:
- ✅ **Droplet**: Ubuntu 22.04 in Singapore region
- ✅ **Firewall**: Ports 22 (SSH), 9090 (Prometheus), 3000 (Grafana) open to your IP
- ✅ **SSH Key**: Configured for passwordless access
- ✅ **Base System**: Updated and ready for monitoring stack installation

## Getting Your Server Information

First, let's get your server details from Terraform:

```bash
# From your local machine (not the server)
cd /Users/webmaster/sites/teaching-prometheus/terraform
terraform output
```

You should see output similar to:
```
droplet_id = "513294049"
droplet_ip = "157.245.57.132" 
ssh_connection = "ssh root@157.245.57.132"
your_ip = "49.228.178.191/32"
```

## Connecting to Your Server

Use the SSH connection string from Terraform output:

```bash
# Replace <droplet-ip> with your actual IP from terraform output
ssh -i /Users/webmaster/.ssh/addskills/addskills-mba -o StrictHostKeyChecking=no root@<droplet-ip>
```

Example:
```bash
ssh -i /Users/webmaster/.ssh/addskills/addskills-mba -o StrictHostKeyChecking=no root@157.245.57.132
```

Once connected, you should see a prompt like:
```
root@prometheus-labs:~#
```

## Verify Your Environment

Let's confirm everything is ready:

```bash
# Check Ubuntu version
lsb_release -a

# Check available disk space
df -h

# Check memory
free -h

# Check CPU info
nproc
cat /proc/cpuinfo | grep "model name" | head -1

# Check network connectivity
ping -c 3 8.8.8.8

# Update system packages
apt update && apt upgrade -y
```

Expected output should show:
- Ubuntu 22.04 LTS
- At least 4GB memory
- 2+ CPU cores
- Internet connectivity working
- System packages updated

## Web Interface Access

After installation, you'll access these interfaces:

- **Prometheus**: `http://<droplet-ip>:9090`
- **Grafana**: `http://<droplet-ip>:3000` (admin/admin initially)

Replace `<droplet-ip>` with your actual server IP from the terraform output.

## Why Native Installation?

We're using native installation (not Docker) because:

### ✅ **Better for Learning**
- See exactly how each component works
- Understand systemd service management
- Learn Linux system administration
- Direct access to logs and configuration files

### ✅ **Production-Like Environment**  
- How most enterprises actually deploy monitoring
- Better performance with direct system access
- Easier debugging and troubleshooting
- Real-world operational experience

### ✅ **Full Control**
- Fine-grained security configuration
- Custom optimization possibilities
- Understanding of all dependencies
- No container abstraction layer

## Security Note

Your Terraform setup includes important security measures:
- **Firewall restrictions**: Only your IP can access the monitoring ports
- **SSH key authentication**: No password login allowed
- **Minimal attack surface**: Only necessary ports are open

Always change default passwords and consider additional security measures for production use.

## Getting Help

If you encounter issues:
1. **Check the troubleshooting guide**: [06-troubleshooting.md](06-troubleshooting.md)
2. **Review logs**: Most services log to journalctl
3. **Verify connectivity**: Ensure your IP hasn't changed
4. **Test locally first**: Many commands can be tested on the server before accessing via web

## What's Next?

Now that your environment is ready, let's start installing the monitoring stack!

**→ Continue to [Basic Installation](02-basic-installation.md)**

---

## Quick Navigation

- **Next**: [Basic Installation](02-basic-installation.md) - Install Prometheus and Node Exporter
- **Contents**: [README.md](README.md) - Full course outline
- **Reference**: [Quick Reference](08-quick-reference.md) - Commands and tips