locals {
  paperless_paths = toset(["data", "media", "export", "consume"])
}

resource "incus_instance" "paperless" {
  depends_on = [incus_instance.postgres]

  running  = true
  type     = "container"
  name     = "paperless"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "ghcr:paperless-ngx/paperless-ngx:3.6.0@sha256:1b19c2776eac9188d3ce2dde9795ef97260c190ba8ad5abf77a3f8a74e2125d0"

  config = {
    "limits.cpu"                           = "2"
    "limits.memory"                        = "3GiB"
    "environment.PAPERLESS_URL"            = "https://paperless.hovirix.dev"
    "environment.PAPERLESS_ENABLE_FLOWER"  = "1"
    "environment.PAPERLESS_ADMIN_USER"     = var.paperless_admin_user
    "environment.PAPERLESS_ADMIN_MAIL"     = var.paperless_admin_email
    "environment.PAPERLESS_ADMIN_PASSWORD" = var.paperless_admin_password
    "environment.PAPERLESS_SECRET_KEY"     = var.paperless_secret_key
    "environment.PAPERLESS_REDIS"          = "redis://valkey.homelab.internal:6379"
    "environment.PAPERLESS_DBENGINE"       = "postgresql"
    "environment.PAPERLESS_DBHOST"         = "postgres.homelab.internal"
    "environment.PAPERLESS_DBPASS"         = var.paperless_db_password
    "environment.PAPERLESS_APPS"           = "allauth.socialaccount.providers.openid_connect"
    "environment.PAPERLESS_SOCIALACCOUNT_PROVIDERS" = jsonencode({
      openid_connect = {
        APPS = [{
          provider_id = "authentik"
          name        = "authentik"
          client_id   = var.paperless_client_id
          secret      = var.paperless_client_secret
          settings = {
            oauth_pkce_enabled = true
            server_url         = "https://authentik.hovirix.dev/application/o/paperless/.well-known/openid-configuration"
          }
        }]
      }
    })
    "environment.PAPERLESS_SOCIAL_AUTO_SIGNUP"                  = "true"
    "environment.PAPERLESS_SOCIAL_ACCOUNT_SYNC_GROUPS"          = "true"
    "environment.PAPERLESS_SOCIAL_ACCOUNT_SYNC_SUPERUSER_GROUP" = "paperless-admins"
    "environment.PAPERLESS_DISABLE_REGULAR_LOGIN"               = "true"
    "environment.PAPERLESS_REDIRECT_LOGIN_TO_SSO"               = "true"
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.paperless
  }

  dynamic "device" {
    for_each = incus_storage_volume.paperless
    content {
      name = device.key
      type = "disk"
      properties = {
        pool   = local.pool
        source = device.value.name
        path   = "/usr/src/paperless/${device.key}"
      }
    }
  }

}

resource "incus_storage_volume" "paperless" {
  lifecycle {
    prevent_destroy = true
  }

  for_each = local.paperless_paths
  name     = "paperless-${each.key}"
  project  = local.project
  pool     = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

resource "incus_storage_volume" "paperless_config" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "paperless-config"
  project = local.project
  pool    = local.pool

  file {
    target_path = "/paperless-start.sh"
    content     = file("${path.module}/files/paperless-ngx/paperless-start.sh")
    mode        = "0555"
  }
}

