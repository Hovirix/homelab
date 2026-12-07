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

module "postgres" {
  source   = "./postgres"
  platform = var.platform
  network  = var.network
}

module "valkey" {
  source   = "./valkey"
  platform = var.platform
  network  = var.network
}
