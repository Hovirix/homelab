module "openclaw" {
  source   = "../../modules/vm"
  name     = "openclaw"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "images:debian/13/cloud"

  config = {
    "limits.cpu"    = "2"
    "limits.memory" = "4GiB"
  }

  devices = {
    eth0 = var.network.nics.openclaw
    data = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.openclaw.name
        path     = "/srv/openclaw"
        "io.bus" = "virtiofs"
      }
    }
  }

  depends_on = [incus_network_acl.openclaw]
}

resource "incus_network_acl" "openclaw" {
  project = "default"
  name    = var.network.nics.openclaw.properties["security.acls"]

  ingress = [
    for rule in [{ peer = var.network.addresses.traefik, port = "18789" }] : {
      action           = "allow"
      state            = "enabled"
      source           = rule.peer
      protocol         = "tcp"
      destination_port = rule.port
    }
  ]

  egress = [
    for rule in [{ peer = var.network.internet, port = "80,443", protocol = "tcp" }] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}
