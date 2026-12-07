module "traefik" {
  source   = "../../modules/oci"
  name     = "traefik"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "docker:library/traefik:v3.8@sha256:00c9734983e74ae35a1fc18eaee9e9da13f3dde95c4e45b3b8c3b60e0dbd2d17"

  config = {
    "environment.CF_DNS_API_TOKEN_FILE" = "/run/secrets/traefik_cf_dns_api_token"
    "oci.gid"                           = "984"
  }

  devices = {
    eth0 = var.network.nics.traefik
    config = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.traefik_config.name
        path     = "/etc/traefik"
        readonly = "true"
      }
    }
    data = {
      type = "disk"
      properties = {
        pool   = var.platform.pool
        source = incus_storage_volume.traefik.name
        path   = "/letsencrypt"
      }
    }
    secrets = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.traefik_secrets.name
        path     = "/run/secrets"
        readonly = "true"
      }
    }
  }

  depends_on = [incus_network_acl.traefik]
}

resource "incus_network_acl" "traefik" {
  project = "default"
  name    = var.network.nics.traefik.properties["security.acls"]

  ingress = [
    for rule in [
      { peer = var.network.addresses.cloudflared, port = "443" },
      { peer = var.network.addresses.alloy, port = "8082" },
      ] : {
      action           = "allow"
      state            = "enabled"
      source           = rule.peer
      protocol         = "tcp"
      destination_port = rule.port
    }
  ]

  egress = [
    for rule in [
      { peer = var.network.addresses.miniflux, port = "8080", protocol = "tcp" },
      { peer = var.network.addresses.authentik, port = "9000", protocol = "tcp" },
      { peer = var.network.addresses.immich, port = "2283", protocol = "tcp" },
      { peer = var.network.addresses.vaultwarden, port = "80", protocol = "tcp" },
      { peer = var.network.addresses.ntfy, port = "8080", protocol = "tcp" },
      { peer = var.network.addresses.paperless, port = "8000", protocol = "tcp" },
      { peer = var.network.addresses["mail-archiver"], port = "5000", protocol = "tcp" },
      { peer = var.network.addresses.openclaw, port = "18789", protocol = "tcp" },
      { peer = var.network.addresses.grafana, port = "3000", protocol = "tcp" },
      { peer = var.network.addresses.loki, port = "3100", protocol = "tcp" },
      { peer = var.network.internet, port = "443", protocol = "tcp" },
      # ACME checks TXT records directly against authoritative nameservers.
      { peer = var.network.internet, port = "53", protocol = "udp" },
      { peer = var.network.internet, port = "53", protocol = "tcp" },
      ] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}
