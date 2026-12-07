resource "incus_instance" "traefik" {
  running  = false
  type     = "container"
  name     = "traefik"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:library/traefik:v3.8@sha256:00c9734983e74ae35a1fc18eaee9e9da13f3dde95c4e45b3b8c3b60e0dbd2d17"

  config = {
    "environment.CF_DNS_API_TOKEN_FILE" = "/run/secrets/traefik_cf_dns_api_token"
    "oci.gid"                           = "984"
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

  device {
    name = "secrets"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.traefik_secrets.name
      path     = "/run/secrets"
      readonly = "true"
    }
  }

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_storage_volume" "traefik" {
  name    = "traefik"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }
}

resource "incus_storage_volume" "traefik_config" {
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

resource "incus_storage_volume" "traefik_secrets" {
  name    = "traefik-secrets"
  project = local.project
  pool    = local.pool
}
