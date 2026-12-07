module "immich_machine_learning" {
  source   = "../../modules/oci"
  name     = "immich-machine-learning"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "ghcr:immich-app/immich-machine-learning:v3.3.6@sha256:14367bfb374b8576ddf49abd67c5ca0190a4c7fcf6303cdad65d7f7bf1a50bc2"
  config   = { "environment.MACHINE_LEARNING_MODEL_REVISION" = "v2" }

  devices = {
    eth0 = var.network.nics["immich-machine-learning"]
    cache = {
      type = "disk"
      properties = {
        pool   = var.platform.pool
        source = incus_storage_volume.immich["immich-model-cache"].name
        path   = "/cache"
      }
    }
  }

  depends_on = [incus_network_acl.immich_machine_learning]
}

resource "incus_network_acl" "immich_machine_learning" {
  project = "default"
  name    = var.network.nics["immich-machine-learning"].properties["security.acls"]

  ingress = [
    for rule in [{ peer = var.network.addresses.immich, port = "3003" }] : {
      action           = "allow"
      state            = "enabled"
      source           = rule.peer
      protocol         = "tcp"
      destination_port = rule.port
    }
  ]

  egress = [
    for rule in [{ peer = var.network.internet, port = "443", protocol = "tcp" }] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}
