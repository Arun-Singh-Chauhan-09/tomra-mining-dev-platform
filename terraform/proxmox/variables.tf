variable "proxmox_endpoint" {
  description = "Proxmox API URL, e.g. https://pve01.example.local:8006/"
  type        = string
}

variable "proxmox_api_token" {
  description = "API token in the form user@realm!tokenid=secret"
  type        = string
  sensitive   = true
}

variable "proxmox_insecure_tls" {
  description = "Allow self-signed Proxmox certificate (lab only)"
  type        = bool
  default     = false
}

variable "proxmox_node" {
  type    = string
  default = "pve01"
}

variable "datastore" {
  type    = string
  default = "local-lvm"
}

variable "network_bridge" {
  type    = string
  default = "vmbr0"
}

variable "vlan_id" {
  description = "VLAN of the engineering network"
  type        = number
  default     = 10
}

variable "ubuntu_template_id" {
  description = "VM ID of the Ubuntu 24.04 cloud-init template"
  type        = number
  default     = 9000
}

variable "windows_template_id" {
  description = "VM ID of the sysprepped Windows Server 2022 template"
  type        = number
  default     = 9001
}
