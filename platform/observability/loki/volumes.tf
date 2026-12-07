resource "incus_storage_volume" "loki" {
  name    = "loki"
  project = var.platform.project
  pool    = var.platform.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

resource "incus_storage_volume" "loki_config" {
  name    = "loki-config"
  project = var.platform.project
  pool    = var.platform.pool

  file {
    target_path = "/loki.yml"
    content     = file("${path.module}/configs/config.yml")
    mode        = "0644"
  }
}
