resource "incus_instance" "victoriametrics" {
  running  = true
  type     = "container"
  name     = "victoriametrics"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:victoriametrics/victoria-metrics:v1.159.0@sha256:96d3d5b7f49e031b9fab57f4972ac792486fa0efa562bcc3b3113dffb6e1ea14"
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
