resource "incus_instance" "valkey" {
  running  = true
  type     = "container"
  name     = "valkey"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:valkey/valkey:9.2.2-alpine@sha256:ae04a5023e8dcdcf6aee74542ca38e1e55769bad888e7b2fb99c232b6a63b21a"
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
