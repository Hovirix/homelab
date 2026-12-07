module "vaultwarden" {
  source   = "../../modules/oci"
  name     = "vaultwarden"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "docker:vaultwarden/server:1.37.5@sha256:4fe17f415f90087377d37c755e0ea3cf189dcc6794e49cdd2a9adbb4937d9e1f"

  config = {
    "environment.DATABASE_URL_FILE"         = "/run/secrets/vaultwarden_database_url"
    "environment.DOMAIN"                    = "https://vaultwarden.hovirix.dev"
    "environment.SIGNUPS_ALLOWED"           = "false"
    "environment.INVITATIONS_ALLOWED"       = "false"
    "environment.SSO_ENABLED"               = "true"
    "environment.SSO_ONLY"                  = "true"
    "environment.SSO_AUTH_ONLY_NOT_SESSION" = "true"
    "environment.SSO_AUTHORITY"             = "https://authentik.hovirix.dev/application/o/vaultwarden/"
    "environment.SSO_CLIENT_ID_FILE"        = "/run/secrets/vaultwarden_client_id"
    "environment.SSO_CLIENT_SECRET_FILE"    = "/run/secrets/vaultwarden_client_secret"
  }

  devices = {
    eth0 = var.network.nics.vaultwarden
    data = {
      type = "disk"
      properties = {
        pool   = var.platform.pool
        source = incus_storage_volume.vaultwarden.name
        path   = "/data"
      }
    }
    secrets = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.vaultwarden_secrets.name
        path     = "/run/secrets"
        readonly = "true"
      }
    }
  }

  depends_on = [incus_network_acl.vaultwarden]
}

resource "incus_network_acl" "vaultwarden" {
  project = "default"
  name    = var.network.nics.vaultwarden.properties["security.acls"]

  ingress = [
    for rule in [{ peer = var.network.addresses.traefik, port = "80" }] : {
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
