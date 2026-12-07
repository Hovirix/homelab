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

module "traefik" {
  source   = "./traefik"
  platform = var.platform
  network  = var.network
}

module "cloudflared" {
  source   = "./cloudflared"
  platform = var.platform
  network  = var.network
}
