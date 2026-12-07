locals {
  authentik_image = "ghcr:goauthentik/server:2026.11.0@sha256:2621c13c611ef730d1c8bbc807bd4d7e2e786738347352f1c9cc05dcbd005398"
  authentik_config = {
    "environment.AUTHENTIK_SECRET_KEY"               = "file:///run/secrets/authentik_secret_key"
    "environment.AUTHENTIK_POSTGRESQL__HOST"         = "postgres.homelab.internal"
    "environment.AUTHENTIK_POSTGRESQL__PORT"         = "5432"
    "environment.AUTHENTIK_POSTGRESQL__NAME"         = "authentik"
    "environment.AUTHENTIK_POSTGRESQL__USER"         = "authentik"
    "environment.AUTHENTIK_POSTGRESQL__PASSWORD"     = "file:///run/secrets/postgres_authentik_password"
    "environment.AUTHENTIK_POSTGRESQL__SSLMODE"      = "disable"
    "environment.AUTHENTIK_DISABLE_UPDATE_CHECK"     = "true"
    "environment.AUTHENTIK_ERROR_REPORTING__ENABLED" = "false"
  }
}

resource "incus_instance" "authentik" {
  running  = false
  type     = "container"
  name     = "authentik"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = local.authentik_image
  config = merge(local.authentik_config, {
    "oci.entrypoint"                           = "dumb-init -- ak server"
    "environment.AUTHENTIK_OUTPOSTS__DISCOVER" = "false"
  })

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.authentik
  }

  device {
    name = "secrets"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.secrets["authentik"].name
      path     = "/run/secrets"
      readonly = "true"
    }
  }

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_storage_volume" "secrets" {
  for_each = toset(["authentik", "authentik-worker"])
  name     = "${each.key}-secrets"
  project  = local.project
  pool     = local.pool
}

resource "incus_storage_volume" "blueprints" {
  name    = "authentik-blueprints"
  project = local.project
  pool    = local.pool

  dynamic "file" {
    for_each = fileset("${path.module}/files/authentik", "*.yaml")
    content {
      target_path        = "/custom/${file.value}"
      content            = file("${path.module}/files/authentik/${file.value}")
      mode               = "0644"
      create_directories = true
      directory_mode     = "0755"
    }
  }
}

resource "incus_instance" "authentik_worker" {
  running  = false
  type     = "container"
  name     = "authentik-worker"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = local.authentik_image
  config = merge(local.authentik_config, {
    "oci.entrypoint"                           = "dumb-init -- ak worker"
    "environment.AUTHENTIK_OUTPOSTS__DISCOVER" = "false"
  })

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics["authentik-worker"]
  }

  device {
    name = "secrets"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.secrets["authentik-worker"].name
      path     = "/run/secrets"
      readonly = "true"
    }
  }

  device {
    name = "blueprints"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = "${incus_storage_volume.blueprints.name}/custom"
      path     = "/blueprints/custom"
      readonly = "true"
    }
  }

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}
