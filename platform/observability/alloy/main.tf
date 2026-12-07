module "alloy" {
  source   = "../../modules/oci"
  name     = "alloy"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "docker:grafana/alloy:v1.22.0@sha256:9acc2529bc1edb7f5b2bd801dd8334ebc80c158e3a9e5526ecd7c9a273d43189"
  config   = { "oci.entrypoint" = "/bin/alloy run --server.http.listen-addr=0.0.0.0:12345 --storage.path=/var/lib/alloy /etc/alloy/config.alloy" }

  devices = {
    eth0 = var.network.nics.alloy
    config = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.alloy_config.name
        path     = "/etc/alloy"
        readonly = "true"
      }
    }
    secrets = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.alloy_secrets.name
        path     = "/run/secrets"
        readonly = "true"
      }
    }
  }

  depends_on = [incus_network_acl.alloy]
}

resource "incus_network_acl" "alloy" {
  project = "default"
  name    = var.network.nics.alloy.properties["security.acls"]

  egress = [
    for rule in [
      { peer = "10.20.0.11", port = "8443", protocol = "tcp" },
      { peer = var.network.addresses.victoriametrics, port = "8428", protocol = "tcp" },
      { peer = var.network.addresses.loki, port = "3100", protocol = "tcp" },
      { peer = var.network.addresses.miniflux, port = "8080", protocol = "tcp" },
      { peer = var.network.addresses.traefik, port = "8082", protocol = "tcp" },
      { peer = var.network.addresses.grafana, port = "3000", protocol = "tcp" },
      { peer = var.network.addresses["postgres-exporter"], port = "9187", protocol = "tcp" },
      { peer = var.network.addresses["valkey-exporter"], port = "9121", protocol = "tcp" },
      ] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}
