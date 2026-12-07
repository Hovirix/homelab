resource "incus_storage_volume" "vaultwarden" {
  name    = "vaultwarden"
  project = var.platform.project
  pool    = var.platform.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

resource "incus_storage_volume" "vaultwarden_secrets" {
  name    = "vaultwarden-secrets"
  project = var.platform.project
  pool    = var.platform.pool
}
