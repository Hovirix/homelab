resource "incus_storage_volume" "alloy_config" {
  name    = "alloy-config"
  project = var.platform.project
  pool    = var.platform.pool

  file {
    target_path = "/config.alloy"
    content     = file("${path.module}/configs/native.alloy")
    mode        = "0644"
  }
}

resource "incus_storage_volume" "alloy_secrets" {
  name    = "alloy-secrets"
  project = var.platform.project
  pool    = var.platform.pool
}
