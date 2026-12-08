resource "incus_instance" "valkey" {
  running  = true
  type     = "container"
  name     = "valkey"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:valkey/valkey:9.2.1-alpine@sha256:89a978dab433c98ba6dfcd06cb94a8adb57ccc465306d35e4e03bd3ce5083b66"
  config = {
    "limits.cpu"     = "1"
    "limits.memory"  = "1GiB"
    "oci.entrypoint" = "docker-entrypoint.sh valkey-server --appendonly yes"
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.valkey
  }

  device {
    name = "data"
    type = "disk"
    properties = {
      pool   = local.pool
      source = incus_storage_volume.valkey.name
      path   = "/data"
    }
  }

}

resource "incus_storage_volume" "valkey" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "valkey"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}
