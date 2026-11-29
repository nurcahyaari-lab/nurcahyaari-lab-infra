output "vm_ips" {
  description = "IP of each VM (handy for the Ansible inventory)"
  value       = module.proxmox.vm_ips
}

output "lxc_ips" {
  description = "IP of each LXC (handy for the Ansible inventory)"
  value       = module.proxmox.lxc_ips
}