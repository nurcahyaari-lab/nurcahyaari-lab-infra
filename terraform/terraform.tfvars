
proxmox_endpoint = "https://100.116.185.117:8006/" # Tailscale IP of the Proxmox host; works on or off the home LAN

node_name       = "homelab"
vm_datastore    = "local-lvm"
image_datastore = "local"
bridge          = "vmbr0"

gateway        = "192.168.1.1"
ssh_public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICP7UI4GRHg0Rh+ekWIkPo0TJTjTwbwTntMAQGNd5ecX homelab"

# Pick IPs OUTSIDE router's DHCP range.
vms = {
  # Control Plane VM
  "k8s-cp" = {
    vm_id   = 201
    cores   = 2
    memory  = 4096
    disk_gb = 40
    ip      = "192.168.1.21/24"
  }
  # Worker Node VM
  "k8s-worker" = {
    vm_id   = 202
    cores   = 6
    memory  = 16384
    disk_gb = 128
    extended_disk = {
      size_gb        = 128
      disk_interface = "virtio1"
    }
    ip      = "192.168.1.22/24"
  }
  # Monitoring VM
  "monitoring" = {
    vm_id   = 203
    cores   = 1
    memory  = 2048
    disk_gb = 40
    ip      = "192.168.1.23/24"
  }
}

lxcs = {
  "adguardhome-lxc" = {
    vm_id            = 1001
    unprivileged     = true
    cores            = 1
    memory           = 128
    swap_memory      = 128
    disk_gb          = 1
    ip               = "192.168.1.24/24"
    operating_system = "alpine_3_24"
  }
  "prebootexecutionenv-lxc" = {
    vm_id              = 1002
    unprivileged       = true
    cores              = 1
    memory             = 512
    swap_memory        = 512
    disk_gb            = 10
    ip                 = "192.168.1.25/24"
    operating_system   = "ubuntu_24_04"
    enable_mount_point = true
  }
}