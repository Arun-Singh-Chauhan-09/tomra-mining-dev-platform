output "vm_ids" {
  description = "Proxmox VM IDs, to put into the Ansible inventory and runbooks"
  value       = { for name, vm in proxmox_virtual_environment_vm.vm : name => vm.vm_id }
}
