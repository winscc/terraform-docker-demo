variable "service_name" {
  description = "Logical name of the service (used in labels)"
  type        = string
}

variable "container_name" {
  description = "Name of the Docker container"
  type        = string
}

variable "network_id" {
  description = "ID of the Docker network to attach the container to"
  type        = string
}

variable "external_port" {
  description = "Host port to expose nginx on"
  type        = number
  default     = 8080

  validation {
    condition     = var.external_port >= 1024 && var.external_port <= 65535
    error_message = "External port must be between 1024 and 65535."
  }
}

variable "index_content" {
  description = "HTML content served as the index page"
  type        = string
  default     = "<h1>Hello from Terraform module!</h1>"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}
