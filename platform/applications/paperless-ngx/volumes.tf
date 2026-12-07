resource "incus_storage_volume" "paperless" {
  for_each = local.paperless_paths
  name     = "paperless-${each.key}"
  project  = var.platform.project
  pool     = var.platform.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

resource "incus_storage_volume" "paperless_config" {
  name    = "paperless-config"
  project = var.platform.project
  pool    = var.platform.pool

  file {
    target_path = "/paperless-start.sh"
    content     = file("${path.module}/configs/paperless-start.sh")
    mode        = "0555"
  }
}

resource "incus_storage_volume" "paperless_secrets" {
  name    = "paperless-secrets"
  project = var.platform.project
  pool    = var.platform.pool
}
