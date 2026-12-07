removed {
  from = incus_storage_volume.swarm

  lifecycle {
    destroy = false
  }
}

resource "incus_storage_volume" "backups" {
  name         = "backups"
  pool         = incus_storage_pool.data.name
  content_type = "filesystem"

  config = {
    "security.shifted" = "true"
  }

  lifecycle {
    prevent_destroy = true
  }
}
