output "vm_ips" {
  description = "IP of each VM (handy for the Ansible inventory)"
  value       = { for name, vm in var.vms : name => split("/", vm.ip)[0] }
}

output "lxc_ips" {
  description = "IP of each LXC (handy for the Ansible inventory)"
  value       = { for name, ct in var.lxcs : name => split("/", ct.ip)[0] }
}