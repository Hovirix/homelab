resource "incus_instance" "miniflux" {
  running  = false
  type     = "container"
  name     = "miniflux"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "ghcr:miniflux/miniflux:2.3.6@sha256:80e9be0525e4aa9f73af94eeead7aa95bbbde719539ca0622ff9c344c6c7e4bf"

  config = {
    "environment.BASE_URL"                       = "https://miniflux.hovirix.dev"
    "environment.LISTEN_ADDR"                    = "0.0.0.0:8080"
    "environment.METRICS_COLLECTOR"              = "1"
    "environment.METRICS_ALLOWED_NETWORKS"       = local.subnet
    "environment.HTTPS"                          = "true"
    "environment.RUN_MIGRATIONS"                 = "1"
    "environment.DATABASE_URL_FILE"              = "/run/secrets/miniflux_database_url"
    "environment.DISABLE_LOCAL_AUTH"             = "true"
    "environment.OAUTH2_PROVIDER"                = "oidc"
    "environment.OAUTH2_OIDC_PROVIDER_NAME"      = "Authentik"
    "environment.OAUTH2_OIDC_DISCOVERY_ENDPOINT" = "https://authentik.hovirix.dev/application/o/miniflux/"
    "environment.OAUTH2_REDIRECT_URL"            = "https://miniflux.hovirix.dev/oauth2/oidc/callback"
    "environment.OAUTH2_CLIENT_ID_FILE"          = "/run/secrets/miniflux_client_id"
    "environment.OAUTH2_CLIENT_SECRET_FILE"      = "/run/secrets/miniflux_client_secret"
    "environment.OAUTH2_USER_CREATION"           = "1"
    "environment.OAUTH2_GROUP_CLAIM"             = "groups"
    "environment.OAUTH2_ADMIN_GROUP"             = "miniflux-admins"
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.miniflux
  }

  device {
    name = "secrets"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.miniflux_secrets.name
      path     = "/run/secrets"
      readonly = "true"
    }
  }

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_storage_volume" "miniflux_secrets" {
  name    = "miniflux-secrets"
  project = local.project
  pool    = local.pool
}
