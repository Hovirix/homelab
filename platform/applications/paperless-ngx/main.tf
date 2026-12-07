locals {
  paperless_paths = toset(["data", "media", "export", "consume"])
}

module "paperless" {
  source   = "../../modules/oci"
  name     = "paperless"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "ghcr:paperless-ngx/paperless-ngx:3.5.1@sha256:8508853b8a0f8394074260957d0be186c8c64f346973b24a7583de4580f306b9"

  config = {
    "oci.entrypoint"                                            = "/etc/paperless/paperless-start.sh"
    "environment.PAPERLESS_URL"                                 = "https://paperless.hovirix.dev"
    "environment.PAPERLESS_ENABLE_FLOWER"                       = "1"
    "environment.PAPERLESS_SECRET_KEY_FILE"                     = "/run/secrets/paperless_secret_key"
    "environment.PAPERLESS_REDIS"                               = "redis://valkey.homelab.internal:6379"
    "environment.PAPERLESS_DBENGINE"                            = "postgresql"
    "environment.PAPERLESS_DBHOST"                              = "postgres.homelab.internal"
    "environment.PAPERLESS_DBPASS_FILE"                         = "/run/secrets/postgres_paperless_password"
    "environment.PAPERLESS_APPS"                                = "allauth.socialaccount.providers.openid_connect"
    "environment.PAPERLESS_SOCIAL_AUTO_SIGNUP"                  = "true"
    "environment.PAPERLESS_SOCIAL_ACCOUNT_SYNC_GROUPS"          = "true"
    "environment.PAPERLESS_SOCIAL_ACCOUNT_SYNC_SUPERUSER_GROUP" = "paperless-admins"
    "environment.PAPERLESS_DISABLE_REGULAR_LOGIN"               = "true"
    "environment.PAPERLESS_REDIRECT_LOGIN_TO_SSO"               = "true"
  }

  devices = merge({
    eth0 = var.network.nics.paperless
    config = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.paperless_config.name
        path     = "/etc/paperless"
        readonly = "true"
      }
    }
    secrets = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.paperless_secrets.name
        path     = "/run/secrets"
        readonly = "true"
      }
    }
    }, {
    for path in local.paperless_paths : path => {
      type = "disk"
      properties = {
        pool   = var.platform.pool
        source = incus_storage_volume.paperless[path].name
        path   = "/usr/src/paperless/${path}"
      }
    }
  })

  depends_on = [incus_network_acl.paperless]
}

resource "incus_network_acl" "paperless" {
  project = "default"
  name    = var.network.nics.paperless.properties["security.acls"]

  ingress = [
    for rule in [{ peer = var.network.addresses.traefik, port = "8000" }] : {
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
      { peer = var.network.addresses.valkey, port = "6379", protocol = "tcp" },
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
