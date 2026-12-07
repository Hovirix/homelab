locals {
  image = "ghcr:goauthentik/server:2026.11.0@sha256:2621c13c611ef730d1c8bbc807bd4d7e2e786738347352f1c9cc05dcbd005398"
  config = {
    "environment.AUTHENTIK_SECRET_KEY"               = "file:///run/secrets/authentik_secret_key"
    "environment.AUTHENTIK_POSTGRESQL__HOST"         = "postgres.homelab.internal"
    "environment.AUTHENTIK_POSTGRESQL__PORT"         = "5432"
    "environment.AUTHENTIK_POSTGRESQL__NAME"         = "authentik"
    "environment.AUTHENTIK_POSTGRESQL__USER"         = "authentik"
    "environment.AUTHENTIK_POSTGRESQL__PASSWORD"     = "file:///run/secrets/postgres_authentik_password"
    "environment.AUTHENTIK_POSTGRESQL__SSLMODE"      = "disable"
    "environment.AUTHENTIK_DISABLE_UPDATE_CHECK"     = "true"
    "environment.AUTHENTIK_ERROR_REPORTING__ENABLED" = "false"
  }
}

module "server" {
  source   = "../../modules/oci"
  name     = "authentik"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = local.image
  config = merge(local.config, {
    "oci.entrypoint"                           = "dumb-init -- ak server"
    "environment.AUTHENTIK_OUTPOSTS__DISCOVER" = "false"
  })

  devices = {
    eth0 = var.network.nics.authentik
    secrets = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.secrets["authentik"].name
        path     = "/run/secrets"
        readonly = "true"
      }
    }
  }

  depends_on = [incus_network_acl.authentik]
}

resource "incus_network_acl" "authentik" {
  project = "default"
  name    = var.network.nics.authentik.properties["security.acls"]

  ingress = [
    for rule in [{ peer = var.network.addresses.traefik, port = "9000" }] : {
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
      ] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}
