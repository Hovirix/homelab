resource "incus_instance" "mail_archiver" {
  running  = false
  type     = "container"
  name     = "mail-archiver"
  project  = local.project
  profiles = [incus_profile.homelab.name]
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

  device {
    name = "eth0"
    type = "nic"
    properties = {
      network                                = "homelab"
      name                                   = "eth0"
      "ipv4.address"                         = local.addresses["mail-archiver"]
      "security.ipv4_filtering"              = "true"
      "security.ipv6_filtering"              = "true"
      "security.acls"                        = incus_network_acl.mail_archiver.name
      "security.acls.default.ingress.action" = "drop"
      "security.acls.default.egress.action"  = "drop"
    }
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
    name = "secrets"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.mail_archiver_secrets.name
      path     = "/run/secrets"
      readonly = "true"
    }
  }

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_network_acl" "mail_archiver" {
  project = "default"
  name    = "homelab-mail-archiver"

  ingress = [
    for rule in [{ peer = local.addresses.traefik, port = "5000" }] : {
      action           = "allow"
      state            = "enabled"
      source           = rule.peer
      protocol         = "tcp"
      destination_port = rule.port
    }
  ]

  egress = [
    for rule in [
      { peer = local.addresses.postgres, port = "5432", protocol = "tcp" },
      { peer = local.internet, port = "443,993", protocol = "tcp" },
      ] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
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
