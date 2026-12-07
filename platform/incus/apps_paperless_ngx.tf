locals {
  paperless_paths = toset(["data", "media", "export", "consume"])
}

resource "incus_instance" "paperless" {
  running  = false
  type     = "container"
  name     = "paperless"
  project  = local.project
  profiles = [incus_profile.homelab.name]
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

  device {
    name = "eth0"
    type = "nic"
    properties = {
      network                                = "homelab"
      name                                   = "eth0"
      "ipv4.address"                         = local.addresses["paperless"]
      "security.ipv4_filtering"              = "true"
      "security.ipv6_filtering"              = "true"
      "security.acls"                        = incus_network_acl.paperless.name
      "security.acls.default.ingress.action" = "drop"
      "security.acls.default.egress.action"  = "drop"
    }
  }

  device {
    name = "config"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.paperless_config.name
      path     = "/etc/paperless"
      readonly = "true"
    }
  }

  device {
    name = "secrets"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.paperless_secrets.name
      path     = "/run/secrets"
      readonly = "true"
    }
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

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_network_acl" "paperless" {
  project = "default"
  name    = "homelab-paperless"

  ingress = [
    for rule in [{ peer = local.addresses.traefik, port = "8000" }] : {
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
      { peer = local.addresses.valkey, port = "6379", protocol = "tcp" },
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

resource "incus_storage_volume" "paperless" {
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
  name    = "paperless-config"
  project = local.project
  pool    = local.pool

  file {
    target_path = "/paperless-start.sh"
    content     = file("${path.module}/files/paperless-ngx/paperless-start.sh")
    mode        = "0555"
  }
}

resource "incus_storage_volume" "paperless_secrets" {
  name    = "paperless-secrets"
  project = local.project
  pool    = local.pool
}
