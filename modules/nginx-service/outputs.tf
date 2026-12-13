output "container_id" {
  description = "The ID of the nginx container"
  value       = docker_container.nginx.id
}

output "container_name" {
  description = "The name of the nginx container"
  value       = docker_container.nginx.name
}

output "external_port" {
  description = "The host port nginx is exposed on"
  value       = var.external_port
}

output "url" {
  description = "The URL to access the nginx service"
  value       = "http://localhost:${var.external_port}"
}
