module "valkey" {
  source   = "../../modules/oci"
  name     = "valkey"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "docker:valkey/valkey:9.2.1-alpine@sha256:89a978dab433c98ba6dfcd06cb94a8adb57ccc465306d35e4e03bd3ce5083b66"
  config   = { "oci.entrypoint" = "docker-entrypoint.sh valkey-server --appendonly yes" }

  devices = {
    eth0 = var.network.nics.valkey
    data = {
      type = "disk"
      properties = {
        pool   = var.platform.pool
        source = incus_storage_volume.valkey.name
        path   = "/data"
      }
    }
  }

  depends_on = [incus_network_acl.valkey]
}

resource "incus_network_acl" "valkey" {
  project = "default"
  name    = var.network.nics.valkey.properties["security.acls"]

  ingress = [
    for rule in [{ peer = join(",", [var.network.addresses.immich, var.network.addresses.paperless, var.network.addresses["valkey-exporter"]]), port = "6379" }] : {
      action           = "allow"
      state            = "enabled"
      source           = rule.peer
      protocol         = "tcp"
      destination_port = rule.port
    }
  ]
}
