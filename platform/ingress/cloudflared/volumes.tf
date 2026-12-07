resource "incus_storage_volume" "cloudflared_secrets" {
  name    = "cloudflared-secrets"
  project = var.platform.project
  pool    = var.platform.pool
}
