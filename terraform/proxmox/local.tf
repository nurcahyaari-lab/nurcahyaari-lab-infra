locals {
  container_templates = {
    alpine_3_24 = {
        id   = proxmox_download_file.alpine_container_3_24.id
        type = "alpine"
    }
    ubuntu_24_04 = {
        id   = proxmox_download_file.ubuntu_container_24_04.id
        type = "ubuntu"
    }
  }
}
