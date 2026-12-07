resource "incus_storage_volume" "postgres" {
  name    = "postgres"
  project = var.platform.project
  pool    = var.platform.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

resource "incus_storage_volume" "postgres_secrets" {
  name    = "postgres-secrets"
  project = var.platform.project
  pool    = var.platform.pool
}

resource "incus_storage_volume" "postgres_config" {
  name    = "postgres-config"
  project = var.platform.project
  pool    = var.platform.pool

  dynamic "file" {
    for_each = toset(["postgresql.conf", "pg_hba.conf", "postgres-reconcile.sh"])
    content {
      target_path = "/${file.value}"
      content     = file("${path.module}/configs/${file.value}")
      mode        = "0644"
    }
  }
}
