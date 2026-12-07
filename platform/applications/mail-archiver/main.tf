module "mail_archiver" {
  source   = "../../modules/oci"
  name     = "mail-archiver"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "docker:s1t5/mailarchiver:2611.3@sha256:5d1e1a2b210f92186aade29bfecbac9001733ae9f51ea7a8375c9d23df24caaa"

  config = {
    "oci.entrypoint"                             = "/bin/sh -ec 'ln -sf /run/secrets/mail_archiver_config /app/appsettings.Production.json; exec dotnet MailArchiver.dll'"
    "environment.AllowedHosts"                   = "mail-archiver.hovirix.dev"
    "environment.Authentication__CookieSameSite" = "Lax"
    "environment.OAuth__Enabled"                 = "true"
    "environment.OAuth__Authority"               = "https://authentik.hovirix.dev/application/o/mail-archiver/"
    "environment.OAuth__DisplayName"             = "Authentik"
    "environment.OAuth__ClientScopes__0"         = "openid"
    "environment.OAuth__ClientScopes__1"         = "profile"
    "environment.OAuth__ClientScopes__2"         = "email"
    "environment.OAuth__AutoRedirect"            = "true"
    "environment.OAuth__AutoApproveUsers"        = "true"
  }

  devices = {
    eth0 = var.network.nics["mail-archiver"]
    keys = {
      type = "disk"
      properties = {
        pool   = var.platform.pool
        source = incus_storage_volume.mail_archiver.name
        path   = "/app/DataProtection-Keys"
      }
    }
    secrets = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.mail_archiver_secrets.name
        path     = "/run/secrets"
        readonly = "true"
      }
    }
  }

  depends_on = [incus_network_acl.mail_archiver]
}

resource "incus_network_acl" "mail_archiver" {
  project = "default"
  name    = var.network.nics["mail-archiver"].properties["security.acls"]

  ingress = [
    for rule in [{ peer = var.network.addresses.traefik, port = "5000" }] : {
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
      { peer = var.network.internet, port = "443,993", protocol = "tcp" },
      ] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}
