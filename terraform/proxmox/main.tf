# Two VMs on an on-prem Proxmox cluster, cloned from prepared templates:
#   devplatform-01  Ubuntu 24.04  GitLab, Artifactory, Linux runner, monitoring
#   winrunner-01    Windows 2022  MSVC build runner
# Configuration inside the VMs is done by Ansible / PowerShell, not here.

terraform {
  required_version = ">= 1.6"
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.66"
    }
  }
}

provider "proxmox" {
  endpoint  = var.proxmox_endpoint
  api_token = var.proxmox_api_token # from TF_VAR_proxmox_api_token, never in git
  insecure  = var.proxmox_insecure_tls
}

locals {
  vms = {
    devplatform-01 = {
      template_id = var.ubuntu_template_id
      cores       = 4
      memory_mb   = 16384
      disk_gb     = 200
      tags        = ["devplatform", "linux"]
    }
    winrunner-01 = {
      template_id = var.windows_template_id
      cores       = 4
      memory_mb   = 8192
      disk_gb     = 150
      tags        = ["devplatform", "windows", "runner"]
    }
  }
}

resource "proxmox_virtual_environment_vm" "vm" {
  for_each  = local.vms
  name      = each.key
  node_name = var.proxmox_node
  tags      = each.value.tags

  clone {
    vm_id = each.value.template_id
  }

  cpu {
    cores = each.value.cores
    type  = "host"
  }

  memory {
    dedicated = each.value.memory_mb
  }

  disk {
    datastore_id = var.datastore
    interface    = "scsi0"
    size         = each.value.disk_gb
  }

  network_device {
    bridge  = var.network_bridge
    vlan_id = var.vlan_id
  }

  agent {
    enabled = true
  }

  # Protect the VM holding all source code from an accidental destroy
  lifecycle {
    prevent_destroy = false # set to true once real data lives on it
  }
}
