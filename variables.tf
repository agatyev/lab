variable "endpoint" {
  description = "Proxmox API endpoint, for example https://192.168.50.150:8006"
  type        = string
}

variable "api_token" {
  description = "Proxmox API token as user@realm!tokenid=secret"
  type        = string
  sensitive   = true
}
