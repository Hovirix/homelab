resource "incus_instance" "borgmatic" {
  type     = "container"
  name     = "backup-native"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "images:debian/13/cloud"

  config = {
    "limits.cpu"    = "1"
    "limits.memory" = "1GiB"
  }

  device {
    name = "eth0"
    type = "nic"
    properties = {
      network                                = "homelab"
      name                                   = "eth0"
      "ipv4.address"                         = local.addresses["backup-native"]
      "security.ipv4_filtering"              = "true"
      "security.ipv6_filtering"              = "true"
      "security.acls"                        = incus_network_acl.backup_native.name
      "security.acls.default.ingress.action" = "drop"
      "security.acls.default.egress.action"  = "drop"
    }
  }

  dynamic "device" {
    for_each = {
      immich          = incus_storage_volume.immich["immich"].name
      mail-archiver   = incus_storage_volume.mail_archiver.name
      openclaw        = incus_storage_volume.openclaw.name
      paperless-data  = incus_storage_volume.paperless["data"].name
      paperless-media = incus_storage_volume.paperless["media"].name
      vaultwarden     = incus_storage_volume.vaultwarden.name
    }
    content {
      name = device.key
      type = "disk"
      properties = {
        pool     = local.pool
        source   = device.value
        path     = "/mnt/applications/${device.key}"
        readonly = "true"
      }
    }
  }
}

resource "incus_network_acl" "backup_native" {
  project = "default"
  name    = "homelab-backup-native"

  egress = [
    for rule in [
      { peer = local.addresses.postgres, port = "5432", protocol = "tcp" },
      { peer = local.internet, port = "23,80,443", protocol = "tcp" },
      ] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}
