resource "proxmox_download_file" "ubuntu_noble" {
  file_name    = "noble-server-cloudimg-amd64.img"
  node_name    = var.node_name
  datastore_id = var.image_datastore
  content_type = "iso"

  url = "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
}

resource "proxmox_download_file" "ubuntu_container_24_04" {
  file_name    = "ubuntu-24.04-standard_24.04-2_amd64.tar.zst"
  node_name    = var.node_name
  datastore_id = var.image_datastore
  content_type = "vztmpl"

  url = "https://download.proxmox.com/images/system/ubuntu-24.04-standard_24.04-2_amd64.tar.zst"
}