resource "incus_storage_volume" "postgres_exporter_secrets" {
  name    = "postgres-exporter-secrets"
  project = var.platform.project
  pool    = var.platform.pool
}
