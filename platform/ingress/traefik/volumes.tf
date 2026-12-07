resource "incus_storage_volume" "traefik" {
  name    = "traefik"
  project = var.platform.project
  pool    = var.platform.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

resource "incus_storage_volume" "traefik_config" {
  name    = "traefik-config"
  project = var.platform.project
  pool    = var.platform.pool

  dynamic "file" {
    for_each = toset(["traefik.yml", "routes.yml"])
    content {
      target_path = "/${file.value}"
      content     = file("${path.module}/configs/${file.value}")
      mode        = "0644"
    }
  }
}

resource "incus_storage_volume" "traefik_secrets" {
  name    = "traefik-secrets"
  project = var.platform.project
  pool    = var.platform.pool
}
