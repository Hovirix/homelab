module "ntfy" {
  source   = "../../modules/oci"
  name     = "ntfy"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "docker:binwiederhier/ntfy:v2.38.3@sha256:874299b207a9815e7a0cf551b3a094241db7604fa2d274bbd86f569154b6ea51"

  config = {
    "oci.entrypoint"                          = "/bin/sh /etc/ntfy/start.sh"
    "oci.uid"                                 = "1000"
    "oci.gid"                                 = "1000"
    "environment.NTFY_BASE_URL"               = "https://ntfy.hovirix.dev"
    "environment.NTFY_LISTEN_HTTP"            = ":8080"
    "environment.NTFY_AUTH_DEFAULT_ACCESS"    = "deny-all"
    "environment.NTFY_AUTH_ACCESS"            = "grafana:grafana:wo,authentik:authentik:wo,reader:grafana:ro,reader:authentik:ro"
    "environment.NTFY_ENABLE_LOGIN"           = "true"
    "environment.NTFY_REQUIRE_LOGIN"          = "true"
    "environment.NTFY_ENABLE_SIGNUP"          = "false"
    "environment.NTFY_ENABLE_RESERVATIONS"    = "false"
    "environment.NTFY_BEHIND_PROXY"           = "true"
    "environment.NTFY_CACHE_DURATION"         = "72h"
    "environment.NTFY_UPSTREAM_BASE_URL"      = "https://ntfy.sh"
    "environment.NTFY_WEB_PUSH_EMAIL_ADDRESS" = "homelab@hovirix.dev"
  }

  devices = {
    eth0 = var.network.nics.ntfy
    config = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.ntfy_config.name
        path     = "/etc/ntfy"
        readonly = "true"
      }
    }
    secrets = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.ntfy_secrets.name
        path     = "/run/secrets"
        readonly = "true"
      }
    }
  }

  depends_on = [incus_network_acl.ntfy]
}

resource "incus_network_acl" "ntfy" {
  project = "default"
  name    = var.network.nics.ntfy.properties["security.acls"]

  ingress = [
    for rule in [{ peer = var.network.addresses.traefik, port = "8080" }] : {
      action           = "allow"
      state            = "enabled"
      source           = rule.peer
      protocol         = "tcp"
      destination_port = rule.port
    }
  ]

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
