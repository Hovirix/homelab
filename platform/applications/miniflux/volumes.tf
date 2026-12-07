resource "incus_storage_volume" "miniflux_secrets" {
  name    = "miniflux-secrets"
  project = var.platform.project
  pool    = var.platform.pool
}
