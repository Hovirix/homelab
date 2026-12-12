resource "incus_instance" "traefik" {
  running  = true
  type     = "container"
  name     = "traefik"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:library/traefik:v3.8@sha256:2726607832a1f9475c4b011547ccc27bba3d29bca70841696e46fd3f3cdaf267"

  config = {
    "limits.cpu"                   = "2"
    "limits.memory"                = "512MiB"
    "environment.CF_DNS_API_TOKEN" = var.traefik_cf_dns_api_token
    "oci.gid"                      = "984"
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.traefik
  }

  device {
    name = "config"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.traefik_config.name
      path     = "/etc/traefik"
      readonly = "true"
    }
  }

  device {
    name = "data"
    type = "disk"
    properties = {
      pool   = local.pool
      source = incus_storage_volume.traefik.name
      path   = "/letsencrypt"
    }
  }

}

resource "incus_storage_volume" "traefik" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "traefik"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }
}

resource "incus_storage_volume" "traefik_config" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "traefik-config"
  project = local.project
  pool    = local.pool

  dynamic "file" {
    for_each = toset(["traefik.yml", "routes.yml"])

    content {
      target_path = "/${file.value}"
      content     = file("${path.module}/files/traefik/${file.value}")
      mode        = "0644"
    }
  }
}

