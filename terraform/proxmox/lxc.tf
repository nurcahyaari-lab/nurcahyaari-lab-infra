moved {
  from = proxmox_virtual_environment_container.ubuntu_container
  to   = proxmox_virtual_environment_container.adguardhome_container
}

moved {
  from = proxmox_virtual_environment_container.adguardhome_container
  to   = proxmox_virtual_environment_container.lxc
}

resource "proxmox_virtual_environment_container" "lxc" {
  for_each = var.lxcs

  description = "Container managed by Opentofu"
  vm_id       = each.value.vm_id
  node_name   = var.node_name

  unprivileged = each.value.unprivileged
  features {
    nesting = true
  }

  cpu {
    cores = each.value.cores
  }

  memory {
    dedicated = each.value.memory
    # Same amount of swap (from the host's swap), so a short spike slows down instead of getting OOM-killed.
    swap = each.value.swap_memory
  }

  initialization {
    hostname = each.key

    ip_config {
      ipv4 {
        address = each.value.ip
        gateway = var.gateway
      }
    }

    dns {
      servers = var.dns_servers
    }

    user_account {
      keys     = [trimspace(var.ssh_public_key)]
      password = var.vm_password
    }
  }

  network_interface {
    name   = "veth0"
    bridge = var.bridge
  }

  disk {
    datastore_id = var.vm_datastore
    size         = each.value.disk_gb
  }

  operating_system {
    # The Alpine template has no SSH server and no Python, so Ansible can't log in yet.
    # ansible/playbooks/lxc_bootstrap.yaml installs them through pve (pct exec).
    template_file_id = local.container_templates[each.value.operating_system].id
    type             = local.container_templates[each.value.operating_system].type
  }

  startup {
    order      = "3"
    up_delay   = "60"
    down_delay = "60"
  }
}