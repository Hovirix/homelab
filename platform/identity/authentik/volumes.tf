resource "incus_storage_volume" "secrets" {
  for_each = toset(["authentik", "authentik-worker"])
  name     = "${each.key}-secrets"
  project  = var.platform.project
  pool     = var.platform.pool
}

resource "incus_storage_volume" "blueprints" {
  name    = "authentik-blueprints"
  project = var.platform.project
  pool    = var.platform.pool

  dynamic "file" {
    for_each = fileset("${path.module}/blueprints", "*.yaml")
    content {
      target_path = "/${file.value}"
      content     = file("${path.module}/blueprints/${file.value}")
      mode        = "0644"
    }
  }
}
