removed {
  from = incus_project.migration

  lifecycle {
    destroy = false
  }
}

resource "incus_project" "homelab" {
  name        = "homelab"
  description = "Native Incus platform"

  config = {
    "features.images"                 = "true"
    "features.networks"               = "false"
    "features.profiles"               = "true"
    "features.storage.volumes"        = "true"
    "restricted"                      = "true"
    "restricted.devices.disk"         = "managed"
    "restricted.devices.nic"          = "managed"
    "restricted.networks.access"      = incus_network.homelab.name
    "restricted.snapshots"            = "allow"
    "restricted.storage-pools.access" = incus_storage_pool.data.name
  }

  lifecycle {
    prevent_destroy = true
  }
}
