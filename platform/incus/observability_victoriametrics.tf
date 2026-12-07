resource "incus_instance" "victoriametrics" {
  running  = false
  type     = "container"
  name     = "victoriametrics"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:victoriametrics/victoria-metrics:v1.157.0@sha256:322a7a92fdcc269280e9c38af94c83bc76827a31b792acbc60e44394e7f29c20"
  config   = { "oci.entrypoint" = "/victoria-metrics-prod -storageDataPath=/victoria-metrics-data -retentionPeriod=90d" }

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

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_storage_volume" "victoriametrics" {
  name    = "victoriametrics"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}
