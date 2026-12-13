variable "network_name" {
  description = "Name of the Docker network"
  type        = string

  validation {
    condition     = length(var.network_name) > 0
    error_message = "Network name cannot be empty."
  }
}

variable "subnet" {
  description = "Subnet CIDR for the Docker network"
  type        = string
  default     = "172.28.0.0/16"
}
