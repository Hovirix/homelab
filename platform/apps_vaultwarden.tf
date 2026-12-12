resource "incus_instance" "vaultwarden" {
  depends_on = [incus_instance.postgres]

  running  = true
  type     = "container"
  name     = "vaultwarden"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:vaultwarden/server:1.37.5@sha256:4fe17f415f90087377d37c755e0ea3cf189dcc6794e49cdd2a9adbb4937d9e1f"

  config = {
    "limits.cpu"                            = "1"
    "limits.memory"                         = "512MiB"
    "environment.DATABASE_URL"              = var.vaultwarden_database_url
    "environment.DOMAIN"                    = "https://vaultwarden.hovirix.dev"
    "environment.SIGNUPS_ALLOWED"           = "false"
    "environment.INVITATIONS_ALLOWED"       = "false"
    "environment.SSO_ENABLED"               = "true"
    "environment.SSO_ONLY"                  = "true"
    "environment.SSO_AUTH_ONLY_NOT_SESSION" = "true"
    "environment.SSO_AUTHORITY"             = "https://authentik.hovirix.dev/application/o/vaultwarden/"
    "environment.SSO_CLIENT_ID"             = var.vaultwarden_client_id
    "environment.SSO_CLIENT_SECRET"         = var.vaultwarden_client_secret
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.vaultwarden
  }

  device {
    name = "data"
    type = "disk"
    properties = {
      pool   = local.pool
      source = incus_storage_volume.vaultwarden.name
      path   = "/data"
    }
  }

}

resource "incus_storage_volume" "vaultwarden" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "vaultwarden"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

