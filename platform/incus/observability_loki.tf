resource "incus_instance" "loki" {
  running  = false
  type     = "container"
  name     = "loki"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:grafana/loki:3.7.11@sha256:4c86f2ad5003304c8da84d29da2279b04eb999d716f8089c88e4fa4a44b0781e"
  config   = { "oci.entrypoint" = "/usr/bin/loki -config.file=/etc/loki/loki.yml" }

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

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_storage_volume" "loki" {
  name    = "loki"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

resource "incus_storage_volume" "loki_config" {
  name    = "loki-config"
  project = local.project
  pool    = local.pool

  file {
    target_path = "/loki.yml"
    content     = file("${path.module}/files/loki/config.yml")
    mode        = "0644"
  }
}
