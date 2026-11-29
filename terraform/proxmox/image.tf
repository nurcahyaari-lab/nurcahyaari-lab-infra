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

  # From Proxmox's template index (`pveam available` / /var/lib/pve-manager/apl-info/).
  checksum           = "45c2978e6b97fe292ada95fe06834276015e5739a594db4de2fdfd830fa0c37942e8ae118fc1e32ffd9154b3f9378b592738b668ea3957db41f2907b86f219de"
  checksum_algorithm = "sha512"

  # 135 MB at pve's ~150 KB/s takes ~15-20 min; the default 600s timed out halfway.
  upload_timeout = 3600
}

# Used by the LXCs. Only ~3.5 MB, but it has no SSH server or Python, see lxc.tf.
resource "proxmox_download_file" "alpine_container_3_24" {
  file_name    = "alpine-3.24-default_20261105_amd64.tar.xz"
  node_name    = var.node_name
  datastore_id = var.image_datastore
  content_type = "vztmpl"

  url = "https://download.proxmox.com/images/system/alpine-3.24-default_20261105_amd64.tar.xz"

  # From Proxmox's template index (`pveam available` / /var/lib/pve-manager/apl-info/).
  checksum           = "5f2ab800b1cf9b9eed768b0cd4b4c395d5bc00a7eda7a185c89111067a25e7ce28d86ffb6d1b3f3181d43d9935e708c713f6b3937f39a5f2839cb56214889c8b"
  checksum_algorithm = "sha512"
}