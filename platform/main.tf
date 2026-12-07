locals {
  project = "homelab"
  pool    = "data"
}

resource "incus_profile" "homelab" {
  name    = "homelab"
  project = local.project

  device {
    name = "root"
    type = "disk"
    properties = {
      path = "/"
      pool = local.pool
    }
  }
}
