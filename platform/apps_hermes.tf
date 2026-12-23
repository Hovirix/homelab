resource "incus_instance" "hermes" {
  type     = "virtual-machine"
  name     = "hermes"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  # Ubuntu 26.04 Desktop (amd64).
  image = "images:807660438d5156582936e7c7c9a89c6cbf36a99a5f9d2f022540ee8d393cf503"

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
    properties = local.nics.hermes
  }

  device {
    name = "state"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.hermes.name
      path     = "/home/ubuntu/.hermes"
      "io.bus" = "virtiofs"
      # Use virtiofsd's always cache mode for SQLite's writable WAL mappings.
      "io.cache" = "unsafe"
    }
  }
}

resource "incus_storage_volume" "hermes" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "hermes"
  project = local.project
  pool    = local.pool

  config = {
    "security.shifted"   = "true"
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }
}
