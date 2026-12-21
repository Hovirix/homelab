removed {
  from = incus_storage_volume.traefik

  lifecycle {
    destroy = false
  }
}

removed {
  from = incus_storage_volume.traefik_config

  lifecycle {
    destroy = false
  }
}

resource "incus_instance" "caddy" {
  running  = true
  type     = "container"
  name     = "caddy"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "ghcr:caddybuilds/caddy-cloudflare:2.11.7@sha256:9c398a17f826530b99e0a68e63ba85f341ddbadc9c2f23668a1aa8f58ce33fb8"

  config = {
    "limits.cpu"                       = "2"
    "limits.memory"                    = "512MiB"
    "environment.CLOUDFLARE_API_TOKEN" = var.caddy_cf_dns_api_token
    "oci.gid"                          = "984"
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.caddy
  }

  device {
    name = "config"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.caddy_config.name
      path     = "/etc/caddy"
      readonly = "true"
    }
  }

  device {
    name = "data"
    type = "disk"
    properties = {
      pool   = local.pool
      source = incus_storage_volume.caddy.name
      path   = "/data"
    }
  }
}

resource "incus_storage_volume" "caddy" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "caddy"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }
}

resource "incus_storage_volume" "caddy_config" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "caddy-config"
  project = local.project
  pool    = local.pool

  file {
    target_path = "/Caddyfile"
    content     = file("${path.module}/files/caddy/Caddyfile")
    mode        = "0644"
  }
}
