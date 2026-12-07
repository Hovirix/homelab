resource "incus_storage_volume" "victoriametrics" {
  name    = "victoriametrics"
  project = var.platform.project
  pool    = var.platform.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}
