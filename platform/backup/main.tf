module "borgmatic" {
  source   = "../modules/container"
  name     = "backup-native"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "images:debian/13/cloud"

  config = {
    "limits.cpu"    = "1"
    "limits.memory" = "1GiB"
  }

  devices = merge({ eth0 = var.network.nics["backup-native"] }, local.backup_disks)

  depends_on = [incus_network_acl.backup_native]
}

resource "incus_network_acl" "backup_native" {
  project = "default"
  name    = var.network.nics["backup-native"].properties["security.acls"]

  egress = [
    for rule in [
      { peer = var.network.addresses.postgres, port = "5432", protocol = "tcp" },
      { peer = var.network.internet, port = "23,80,443", protocol = "tcp" },
      ] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}
