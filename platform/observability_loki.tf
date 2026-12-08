resource "incus_instance" "loki" {
  running  = true
  type     = "container"
  name     = "loki"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:grafana/loki:3.7.11@sha256:4c86f2ad5003304c8da84d29da2279b04eb999d716f8089c88e4fa4a44b0781e"

  config = {
    "limits.cpu"    = "2"
    "limits.memory" = "2GiB"
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.loki
  }

  device {
    name = "data"
    type = "disk"
    properties = {
      pool   = local.pool
      source = incus_storage_volume.loki.name
      path   = "/loki"
    }
  }

  device {
    name = "config"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.loki_config.name
      path     = "/etc/loki"
      readonly = "true"
    }
  }

}

resource "incus_storage_volume" "loki" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "loki"
  project = local.project
  pool    = local.pool

  config = {
    "initial.uid"        = "10001"
    "initial.gid"        = "10001"
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

resource "incus_storage_volume" "loki_config" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "loki-config"
  project = local.project
  pool    = local.pool

  file {
    target_path = "/local-config.yaml"
    content     = file("${path.module}/files/loki/config.yml")
    mode        = "0644"
  }
}
