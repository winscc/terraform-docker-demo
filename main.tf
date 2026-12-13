terraform {
  required_version = ">= 1.5.0"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 4.0"
    }
  }
}

provider "docker" {}

module "web_network" {
  source = "./modules/docker-network"

  network_name = "terraform-demo-net-${var.environment}"
  subnet       = "172.28.0.0/16"
}

module "web_service_1" {
  source = "./modules/nginx-service"

  service_name   = "web-1"
  container_name = "web-1-${var.environment}"
  network_id     = module.web_network.network_id
  external_port  = 8081
  index_content  = "<h1>Service 1 - from module!</h1>"
  environment    = var.environment
}

module "web_service_2" {
  source = "./modules/nginx-service"

  service_name   = "web-2"
  container_name = "web-2-${var.environment}"
  network_id     = module.web_network.network_id
  external_port  = 8082
  index_content  = "<h1>Service 2 - same module, different params!</h1>"
  environment    = var.environment
}
