output "service_1_url" {
  description = "URL of service 1"
  value       = module.web_service_1.url
}

output "service_2_url" {
  description = "URL of service 2"
  value       = module.web_service_2.url
}

output "network_id" {
  description = "Docker network ID"
  value       = module.web_network.network_id
}
