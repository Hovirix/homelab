resource "incus_instance" "mail_archiver" {
  running  = false
  type     = "container"
  name     = "mail-archiver"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:s1t5/mailarchiver:2611.3@sha256:5d1e1a2b210f92186aade29bfecbac9001733ae9f51ea7a8375c9d23df24caaa"

  config = {
    "oci.entrypoint"                                   = ""
    "environment.ConnectionStrings__DefaultConnection" = "Host=postgres;Database=mail_archiver;Username=mail_archiver;Password=${var.postgres_mail_archiver_password}"
    "environment.Authentication__Username"             = var.mail_archiver_admin_user
    "environment.Authentication__Password"             = var.mail_archiver_admin_password
    "environment.OAuth__ClientId"                      = var.mail_archiver_client_id
    "environment.OAuth__ClientSecret"                  = var.mail_archiver_client_secret
    "environment.OAuth__AdminEmails__0"                = var.mail_archiver_admin_email
    "environment.Security__EncryptionKey"              = var.mail_archiver_encryption_key
    "environment.AllowedHosts"                         = "mail-archiver.hovirix.dev"
    "environment.Authentication__CookieSameSite"       = "Lax"
    "environment.OAuth__Enabled"                       = "true"
    "environment.OAuth__Authority"                     = "https://authentik.hovirix.dev/application/o/mail-archiver/"
    "environment.OAuth__DisplayName"                   = "Authentik"
    "environment.OAuth__ClientScopes__0"               = "openid"
    "environment.OAuth__ClientScopes__1"               = "profile"
    "environment.OAuth__ClientScopes__2"               = "email"
    "environment.OAuth__AutoRedirect"                  = "true"
    "environment.OAuth__AutoApproveUsers"              = "true"
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics["mail-archiver"]
  }

  device {
    name = "keys"
    type = "disk"
    properties = {
      pool   = local.pool
      source = incus_storage_volume.mail_archiver.name
      path   = "/app/DataProtection-Keys"
    }
  }

  device {
    name = "config"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = "${incus_storage_volume.mail_archiver_config.name}/appsettings.Production.json"
      path     = "/app/appsettings.Production.json"
      readonly = "true"
    }
  }

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_storage_volume" "mail_archiver" {
  name    = "mail-archiver"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

resource "incus_storage_volume" "mail_archiver_secrets" {
  name    = "mail-archiver-secrets"
  project = local.project
  pool    = local.pool
}

resource "incus_storage_volume" "mail_archiver_config" {
  name    = "mail-archiver-config"
  project = local.project
  pool    = local.pool

  file {
    target_path = "/appsettings.Production.json"
    content     = file("${path.module}/files/mail-archiver/appsettings.Production.json")
    mode        = "0444"
  }
}
