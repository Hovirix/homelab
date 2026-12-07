resource "incus_storage_volume" "immich" {
  for_each = toset(["immich", "immich-model-cache"])
  name     = each.key
  project  = var.platform.project
  pool     = var.platform.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

resource "incus_storage_volume" "immich_secrets" {
  name    = "immich-secrets"
  project = var.platform.project
  pool    = var.platform.pool
}
