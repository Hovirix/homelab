resource "incus_instance" "vaultwarden" {
  depends_on = [incus_instance.postgres]

  running  = true
  type     = "container"
  name     = "vaultwarden"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:vaultwarden/server:1.38.0@sha256:56a42f2a8c00a9cdc4ba9e4bcbbe752799d2fa602544b380aa487ca1013ff950"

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

