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
    name       = "eth0"
    type       = "nic"
    properties = local.nics["backup-native"]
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
