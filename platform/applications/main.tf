variable "platform" {
  type = object({
    project  = string
    pool     = string
    profiles = list(string)
  })
}

variable "network" {
  type = object({
    addresses = map(string)
    internet  = string
    nics = map(object({
      type       = string
      properties = map(string)
    }))
  })
}

module "immich" {
  source   = "./immich"
  platform = var.platform
  network  = var.network
}

module "mail_archiver" {
  source   = "./mail-archiver"
  platform = var.platform
  network  = var.network
}

module "miniflux" {
  source   = "./miniflux"
  platform = var.platform
  network  = var.network
}

module "ntfy" {
  source   = "./ntfy"
  platform = var.platform
  network  = var.network
}

module "openclaw" {
  source   = "./openclaw"
  platform = var.platform
  network  = var.network
}

module "paperless_ngx" {
  source   = "./paperless-ngx"
  platform = var.platform
  network  = var.network
}

module "vaultwarden" {
  source   = "./vaultwarden"
  platform = var.platform
  network  = var.network
}
