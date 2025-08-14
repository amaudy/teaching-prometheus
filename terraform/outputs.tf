output "droplet_ip" {
  description = "Public IP address of the Prometheus droplet"
  value       = digitalocean_droplet.prometheus_server.ipv4_address
}

output "droplet_id" {
  description = "ID of the Prometheus droplet"
  value       = digitalocean_droplet.prometheus_server.id
}

output "prometheus_url" {
  description = "Prometheus web interface URL"
  value       = "http://${digitalocean_droplet.prometheus_server.ipv4_address}:9090"
}

output "grafana_url" {
  description = "Grafana web interface URL"
  value       = "http://${digitalocean_droplet.prometheus_server.ipv4_address}:3000"
}

output "ssh_connection" {
  description = "SSH connection command"
  value       = "ssh root@${digitalocean_droplet.prometheus_server.ipv4_address}"
}

output "your_ip" {
  description = "Your current IP address used for firewall rules"
  value       = local.my_ip
}