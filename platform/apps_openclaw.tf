resource "incus_instance" "openclaw" {
  type     = "virtual-machine"
  name     = "openclaw"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "images:ubuntu/26.04/desktop"

  config = {
    "limits.cpu"    = "4"
    "limits.memory" = "8GiB"
  }

  device {
    name = "root"
    type = "disk"
    properties = {
      pool = local.pool
      path = "/"
      size = "32GiB"
    }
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
      pool   = local.pool
      source = incus_storage_volume.openclaw_state.name
    }
  }
}

resource "incus_storage_volume" "openclaw_state" {
  lifecycle {
    prevent_destroy = true
  }

  name         = "openclaw-state"
  project      = local.project
  pool         = local.pool
  content_type = "block"

  config = {
    size                 = "10GiB"
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }
}

resource "incus_storage_volume" "openclaw" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "openclaw"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}
