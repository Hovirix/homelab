resource "incus_instance" "vaultwarden" {
  running  = false
  type     = "container"
  name     = "vaultwarden"
  project  = local.project
  profiles = [incus_profile.homelab.name]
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

  device {
    name = "eth0"
    type = "nic"
    properties = {
      network                                = "homelab"
      name                                   = "eth0"
      "ipv4.address"                         = local.addresses["vaultwarden"]
      "security.ipv4_filtering"              = "true"
      "security.ipv6_filtering"              = "true"
      "security.acls"                        = incus_network_acl.vaultwarden.name
      "security.acls.default.ingress.action" = "drop"
      "security.acls.default.egress.action"  = "drop"
    }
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

  device {
    name = "secrets"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.vaultwarden_secrets.name
      path     = "/run/secrets"
      readonly = "true"
    }
  }

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_network_acl" "vaultwarden" {
  project = "default"
  name    = "homelab-vaultwarden"

  ingress = [
    for rule in [{ peer = local.addresses.traefik, port = "80" }] : {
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
      { peer = local.internet, port = "443", protocol = "tcp" },
      ] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}

resource "incus_storage_volume" "vaultwarden" {
  name    = "vaultwarden"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

resource "incus_storage_volume" "vaultwarden_secrets" {
  name    = "vaultwarden-secrets"
  project = local.project
  pool    = local.pool
}
