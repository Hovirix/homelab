module "cloudflared" {
  source   = "../../modules/oci"
  name     = "cloudflared"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "docker:cloudflare/cloudflared:2026.12.0@sha256:cfe98613e211b393c5dd7dfd7adc4d302a16d87d7601b5f193edf343cc1e0254"

  config = {
    "oci.entrypoint" = "cloudflared tunnel --no-autoupdate --metrics 0.0.0.0:2000 run --token-file /run/secrets/cloudflared_tunnel_token"
  }

  devices = {
    eth0 = var.network.nics.cloudflared
    secrets = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.cloudflared_secrets.name
        path     = "/run/secrets"
        readonly = "true"
      }
    }
  }

  depends_on = [incus_network_acl.cloudflared]
}

resource "incus_network_acl" "cloudflared" {
  project = "default"
  name    = var.network.nics.cloudflared.properties["security.acls"]

  egress = [
    for rule in [
      { peer = var.network.addresses.traefik, port = "443", protocol = "tcp" },
      { peer = var.network.internet, port = "443,7844", protocol = "tcp" },
      { peer = var.network.internet, port = "7844", protocol = "udp" },
      ] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}
