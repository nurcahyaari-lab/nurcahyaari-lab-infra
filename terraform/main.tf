terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.123.1" # x-release-please-version
    }
    tailscale = {
      source  = "tailscale/tailscale"
      version = "~> 0.30.0"
    }
  }

  backend "s3" {
    bucket = "homelab-tfstate"
    region = "auto"
    key    = "terraform.tfstate"

    skip_credentials_validation = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    skip_s3_checksum            = true
    use_path_style              = true
    use_lockfile                = true # remove this line if R2 rejects locking
  }
}

# Providers are configured once here and inherited by the child modules.
provider "proxmox" {
  endpoint  = var.proxmox_endpoint
  api_token = var.proxmox_api_token
  insecure  = true # Proxmox uses a self-signed certificate

  # A few provider features use SSH to the host. Uses your local ssh-agent key.
  ssh {
    agent    = true
    username = "root"

    # By default the provider SSHes to the node's LAN IP as reported by Proxmox,
    # which is unreachable off the home network. Reuse the endpoint's host instead.
    node {
      name    = var.node_name
      address = regex("^https?://([^:/]+)", var.proxmox_endpoint)[0]
    }
  }
}

# Same host, logged in as root@pam with a password instead of the token.
# Used only for LXCs: Proxmox refuses bind mount points (mount_point with a host path)
# to anything but a root@pam password login, API tokens included.
provider "proxmox" {
  alias    = "root"
  endpoint = var.proxmox_endpoint
  username = "root@pam"
  password = var.proxmox_root_password
  insecure = true

  ssh {
    agent    = true
    username = "root"

    node {
      name    = var.node_name
      address = regex("^https?://([^:/]+)", var.proxmox_endpoint)[0]
    }
  }
}

# Reads TAILSCALE_OAUTH_CLIENT_ID and TAILSCALE_OAUTH_CLIENT_SECRET from .env.
# tailnet "-" means the tailnet the OAuth client belongs to.
provider "tailscale" {
  tailnet = "-"
}

module "proxmox" {
  source = "./proxmox"

  providers = {
    proxmox      = proxmox
    proxmox.root = proxmox.root
  }

  node_name       = var.node_name
  vm_datastore    = var.vm_datastore
  image_datastore = var.image_datastore
  bridge          = var.bridge
  gateway         = var.gateway
  dns_servers     = var.dns_servers
  ssh_public_key  = var.ssh_public_key
  vm_password     = var.vm_password
  vms             = var.vms
  lxcs            = var.lxcs
}


module "tailscale" {
  source = "./tailscale"

  routes = var.tailscale_routes
}
