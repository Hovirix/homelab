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
    name       = "eth0"
    type       = "nic"
    properties = local.nics.openclaw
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

resource "incus_storage_volume" "openclaw" {
  name    = "openclaw"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}
