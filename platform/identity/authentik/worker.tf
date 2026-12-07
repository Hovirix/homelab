module "worker" {
  source   = "../../modules/oci"
  name     = "authentik-worker"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = local.image
  config = merge(local.config, {
    "oci.entrypoint"                           = "dumb-init -- ak worker"
    "environment.AUTHENTIK_OUTPOSTS__DISCOVER" = "false"
  })

  devices = {
    eth0 = var.network.nics["authentik-worker"]
    secrets = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.secrets["authentik-worker"].name
        path     = "/run/secrets"
        readonly = "true"
      }
    }
    blueprints = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.blueprints.name
        path     = "/blueprints"
        readonly = "true"
      }
    }
  }

  depends_on = [incus_network_acl.authentik_worker]
}

resource "incus_network_acl" "authentik_worker" {
  project = "default"
  name    = var.network.nics["authentik-worker"].properties["security.acls"]

  egress = [
    for rule in [
      { peer = var.network.addresses.postgres, port = "5432", protocol = "tcp" },
      { peer = var.network.internet, port = "443", protocol = "tcp" },
      ] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}
