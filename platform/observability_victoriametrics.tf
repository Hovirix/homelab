resource "incus_instance" "victoriametrics" {
  running  = true
  type     = "container"
  name     = "victoriametrics"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:victoriametrics/victoria-metrics:v1.158.0@sha256:ba4d76cc1259e3cd11333778b303a9ba3e0929c7d6331888596abb056b31e4af"
  config = {
    "limits.cpu"     = "2"
    "limits.memory"  = "2GiB"
    "oci.entrypoint" = "/victoria-metrics-prod -storageDataPath=/victoria-metrics-data -retentionPeriod=90d"
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.victoriametrics
  }

  device {
    name = "data"
    type = "disk"
    properties = {
      pool   = local.pool
      source = incus_storage_volume.victoriametrics.name
      path   = "/victoria-metrics-data"
    }
  }

}

resource "incus_storage_volume" "victoriametrics" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "victoriametrics"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}
