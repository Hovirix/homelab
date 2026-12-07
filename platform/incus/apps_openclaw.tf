resource "incus_instance" "openclaw" {
  type     = "virtual-machine"
  name     = "openclaw"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "images:debian/13/cloud"

  config = {
    "limits.cpu"    = "2"
    "limits.memory" = "4GiB"
  }

  device {
    name = "eth0"
    type = "nic"
    properties = {
      network                                = "homelab"
      name                                   = "eth0"
      "ipv4.address"                         = local.addresses["openclaw"]
      "security.ipv4_filtering"              = "true"
      "security.ipv6_filtering"              = "true"
      "security.acls"                        = incus_network_acl.openclaw.name
      "security.acls.default.ingress.action" = "drop"
      "security.acls.default.egress.action"  = "drop"
    }
  }

  device {
    name = "data"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.openclaw.name
      path     = "/srv/openclaw"
      "io.bus" = "virtiofs"
    }
  }
}

resource "incus_network_acl" "openclaw" {
  project = "default"
  name    = "homelab-openclaw"

  ingress = [
    for rule in [{ peer = local.addresses.traefik, port = "18789" }] : {
      action           = "allow"
      state            = "enabled"
      source           = rule.peer
      protocol         = "tcp"
      destination_port = rule.port
    }
  ]

  egress = [
    for rule in [{ peer = local.internet, port = "80,443", protocol = "tcp" }] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}

resource "incus_storage_volume" "openclaw" {
  name    = "openclaw"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}
