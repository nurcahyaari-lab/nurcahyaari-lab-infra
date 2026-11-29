resource "proxmox_virtual_environment_container" "ubuntu_container" {
    for_each = var.lxcs

    description = "Ubuntu Container managed by Opentofu"
    vm_id       = each.values.vm_id
    node_name    = each.name
    
    unprivileged = each.unprivileged
    features {
        nesting = true
    }

    initialization {
        hostname = "terraform-provider-proxmox-ubuntu-container"

        ip_config {
            ipv4 {
                address = "dhcp"
            }
        }

        user_account {
            keys = [
                trimspace(tls_private_key.ubuntu_container_key.public_key_openssh)
            ]
            password = var.vm_password
        }
    }

    network_interface {
        name = "veth0"
    }

    disk {
        datastore_id = var.vm_datastore
        size         = each.value.disk_gb
    }

    operating_system {
        template_file_id = proxmox_virtual_environment_download_file.ubuntu_container_24_04.id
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