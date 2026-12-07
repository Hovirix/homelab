module "valkey_exporter" {
  source   = "../../modules/oci"
  name     = "valkey-exporter"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "docker:oliver006/redis_exporter:v1.99.0@sha256:2c0cdc2452096b5af460d870e72fa6ee2ebb971780f443a616885685d2c0ebad"

  config  = { "environment.REDIS_ADDR" = "redis://valkey.homelab.internal:6379" }
  devices = { eth0 = var.network.nics["valkey-exporter"] }

  depends_on = [incus_network_acl.valkey_exporter]
}

resource "incus_network_acl" "valkey_exporter" {
  project = "default"
  name    = var.network.nics["valkey-exporter"].properties["security.acls"]

  ingress = [
    for rule in [{ peer = var.network.addresses.alloy, port = "9121" }] : {
      action           = "allow"
      state            = "enabled"
      source           = rule.peer
      protocol         = "tcp"
      destination_port = rule.port
    }
  ]

  egress = [
    for rule in [{ peer = var.network.addresses.valkey, port = "6379", protocol = "tcp" }] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}
