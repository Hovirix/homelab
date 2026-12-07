module "loki" {
  source   = "../../modules/oci"
  name     = "loki"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "docker:grafana/loki:3.7.11@sha256:4c86f2ad5003304c8da84d29da2279b04eb999d716f8089c88e4fa4a44b0781e"
  config   = { "oci.entrypoint" = "/usr/bin/loki -config.file=/etc/loki/loki.yml" }

  devices = {
    eth0 = var.network.nics.loki
    data = {
      type = "disk"
      properties = {
        pool   = var.platform.pool
        source = incus_storage_volume.loki.name
        path   = "/loki"
      }
    }
    config = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.loki_config.name
        path     = "/etc/loki"
        readonly = "true"
      }
    }
  }

  depends_on = [incus_network_acl.loki]
}

resource "incus_network_acl" "loki" {
  project = "default"
  name    = var.network.nics.loki.properties["security.acls"]

  ingress = [
    for rule in [{
      peer = join(",", ["10.100.0.1", var.network.addresses.alloy, var.network.addresses.grafana, var.network.addresses.traefik])
      port = "3100"
      }] : {
      action           = "allow"
      state            = "enabled"
      source           = rule.peer
      protocol         = "tcp"
      destination_port = rule.port
    }
  ]
}
