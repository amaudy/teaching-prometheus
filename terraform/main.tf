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

  tags = ["prometheus", "labs", "monitoring"]
}