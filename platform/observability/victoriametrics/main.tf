module "victoriametrics" {
  source   = "../../modules/oci"
  name     = "victoriametrics"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "docker:victoriametrics/victoria-metrics:v1.157.0@sha256:322a7a92fdcc269280e9c38af94c83bc76827a31b792acbc60e44394e7f29c20"
  config   = { "oci.entrypoint" = "/victoria-metrics-prod -storageDataPath=/victoria-metrics-data -retentionPeriod=90d" }

  devices = {
    eth0 = var.network.nics.victoriametrics
    data = {
      type = "disk"
      properties = {
        pool   = var.platform.pool
        source = incus_storage_volume.victoriametrics.name
        path   = "/victoria-metrics-data"
      }
    }
  }

  depends_on = [incus_network_acl.victoriametrics]
}

resource "incus_network_acl" "victoriametrics" {
  project = "default"
  name    = var.network.nics.victoriametrics.properties["security.acls"]

  ingress = [
    for rule in [{ peer = join(",", [var.network.addresses.alloy, var.network.addresses.grafana]), port = "8428" }] : {
      action           = "allow"
      state            = "enabled"
      source           = rule.peer
      protocol         = "tcp"
      destination_port = rule.port
    }
  ]
}
