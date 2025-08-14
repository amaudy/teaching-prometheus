terraform {
  required_providers {
    digitalocean = {
      source  = "digitalocean/digitalocean"
      version = "~> 2.0"
    }
    http = {
      source  = "hashicorp/http"
      version = "~> 3.0"
    }
  }
}

provider "digitalocean" {
  token = var.digitalocean_token
}

data "http" "myip" {
  url = "https://ipv4.icanhazip.com"
}

locals {
  my_ip = "${chomp(data.http.myip.response_body)}/32"
}

resource "digitalocean_firewall" "prometheus_firewall" {
  name = "prometheus-labs-firewall"

  droplet_ids = [digitalocean_droplet.prometheus_server.id]

  inbound_rule {
    protocol         = "tcp"
    port_range       = "22"
    source_addresses = [local.my_ip]
  }

  inbound_rule {
    protocol         = "tcp"
    port_range       = "9090"
    source_addresses = [local.my_ip]
  }

  inbound_rule {
    protocol         = "tcp"
    port_range       = "3000"
    source_addresses = [local.my_ip]
  }

  inbound_rule {
    protocol         = "tcp"
    port_range       = "80"
    source_addresses = [local.my_ip]
  }

  inbound_rule {
    protocol         = "tcp"
    port_range       = "443"
    source_addresses = [local.my_ip]
  }

  outbound_rule {
    protocol              = "tcp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "udp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "icmp"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }
}

resource "digitalocean_droplet" "prometheus_server" {
  image    = "ubuntu-22-04-x64"
  name     = "prometheus-labs"
  region   = "sgp1"
  size     = "s-2vcpu-4gb"
  ssh_keys = [var.ssh_key_id]

  user_data = <<-EOF
    #!/bin/bash
    apt-get update
    apt-get install -y docker.io docker-compose
    systemctl start docker
    systemctl enable docker
    usermod -aG docker root
    
    # Create prometheus directory
    mkdir -p /opt/prometheus
    cd /opt/prometheus
    
    # Create basic docker-compose for Prometheus and Grafana
    cat > docker-compose.yml << 'COMPOSE_EOF'
version: '3.8'
services:
  prometheus:
    image: prom/prometheus:latest
    container_name: prometheus
    ports:
      - "9090:9090"
    volumes:
      - ./prometheus.yml:/etc/prometheus/prometheus.yml
      - prometheus_data:/prometheus
    command:
      - '--config.file=/etc/prometheus/prometheus.yml'
      - '--storage.tsdb.path=/prometheus'
      - '--web.console.libraries=/etc/prometheus/console_libraries'
      - '--web.console.templates=/etc/prometheus/consoles'
      - '--storage.tsdb.retention.time=200h'
      - '--web.enable-lifecycle'
    restart: unless-stopped

  grafana:
    image: grafana/grafana:latest
    container_name: grafana
    ports:
      - "3000:3000"
    volumes:
      - grafana_data:/var/lib/grafana
    environment:
      - GF_SECURITY_ADMIN_PASSWORD=admin123
    restart: unless-stopped

volumes:
  prometheus_data:
  grafana_data:
COMPOSE_EOF

    # Create basic prometheus config
    cat > prometheus.yml << 'PROM_EOF'
global:
  scrape_interval: 15s
  evaluation_interval: 15s

rule_files:
  # - "first_rules.yml"
  # - "second_rules.yml"

scrape_configs:
  - job_name: "prometheus"
    static_configs:
      - targets: ["localhost:9090"]
PROM_EOF

    # Start the services
    docker-compose up -d
  EOF

  tags = ["prometheus", "labs", "monitoring"]
}