resource "incus_storage_volume" "ntfy_config" {
  name    = "ntfy-config"
  project = var.platform.project
  pool    = var.platform.pool

  file {
    target_path = "/start.sh"
    content     = file("${path.module}/configs/start.sh")
    mode        = "0555"
  }
}

resource "incus_storage_volume" "ntfy_secrets" {
  name    = "ntfy-secrets"
  project = var.platform.project
  pool    = var.platform.pool
}
