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
    name = "state"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.openclaw.name
      path     = "/home/ubuntu/.openclaw"
      "io.bus" = "virtiofs"
      # Incus uses virtiofsd's always cache mode here, which supports SQLite's writable WAL mappings.
      "io.cache" = "unsafe"
    }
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
    "security.shifted"   = "true"
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }
}

removed {
  from = incus_storage_volume.openclaw_state

  lifecycle {
    destroy = false
  }
}

removed {
  from = incus_storage_volume.openclaw_files

  lifecycle {
    destroy = false
  }
}
