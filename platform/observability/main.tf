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

module "grafana" {
  source   = "./grafana"
  platform = var.platform
  network  = var.network
}

module "victoriametrics" {
  source   = "./victoriametrics"
  platform = var.platform
  network  = var.network
}

module "loki" {
  source   = "./loki"
  platform = var.platform
  network  = var.network
}

module "alloy" {
  source   = "./alloy"
  platform = var.platform
  network  = var.network
}

module "postgres_exporter" {
  source   = "./postgres-exporter"
  platform = var.platform
  network  = var.network
}

module "valkey_exporter" {
  source   = "./valkey-exporter"
  platform = var.platform
  network  = var.network
}
