resource "proxmox_virtual_environment_container" "ubuntu_container" {
  for_each = var.lxcs

  description = "Ubuntu Container managed by Opentofu"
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
    template_file_id = proxmox_download_file.ubuntu_container_24_04.id
    # Or you can use a volume ID, as obtained from a "pvesm list <storage>"
    # template_file_id = "local:vztmpl/jammy-server-cloudimg-amd64.tar.gz"
    type = "ubuntu"
  }

  startup {
    order      = "3"
    up_delay   = "60"
    down_delay = "60"
  }
}