locals {
  project = "homelab"
  pool    = "data"

  platform = {
    project  = local.project
    pool     = local.pool
    profiles = [incus_profile.homelab.name]
  }
}

resource "incus_profile" "homelab" {
  name    = "homelab"
  project = local.project

  device {
    name = "root"
    type = "disk"
    properties = {
      path = "/"
      pool = local.pool
    }
  }
}

module "data" {
  source   = "./data"
  platform = local.platform
  network  = local.network
}

module "applications" {
  source   = "./applications"
  platform = local.platform
  network  = local.network
}

module "ingress" {
  source   = "./ingress"
  platform = local.platform
  network  = local.network
}

module "identity" {
  source   = "./identity"
  platform = local.platform
  network  = local.network
}

module "observability" {
  source   = "./observability"
  platform = local.platform
  network  = local.network
}

module "backup" {
  source   = "./backup"
  platform = local.platform
  network  = local.network

  depends_on = [module.applications]
}
