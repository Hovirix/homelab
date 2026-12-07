resource "incus_storage_volume" "mail_archiver" {
  name    = "mail-archiver"
  project = var.platform.project
  pool    = var.platform.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

resource "incus_storage_volume" "mail_archiver_secrets" {
  name    = "mail-archiver-secrets"
  project = var.platform.project
  pool    = var.platform.pool
}
