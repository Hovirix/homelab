locals {
  authentik_image = "ghcr:goauthentik/server:2026.11.0@sha256:2621c13c611ef730d1c8bbc807bd4d7e2e786738347352f1c9cc05dcbd005398"
  authentik_config = {
    "environment.AUTHENTIK_SECRET_KEY"               = var.authentik_secret_key
    "environment.AUTHENTIK_POSTGRESQL__HOST"         = "postgres.homelab.internal"
    "environment.AUTHENTIK_POSTGRESQL__PORT"         = "5432"
    "environment.AUTHENTIK_POSTGRESQL__NAME"         = "authentik"
    "environment.AUTHENTIK_POSTGRESQL__USER"         = "authentik"
    "environment.AUTHENTIK_POSTGRESQL__PASSWORD"     = var.postgres_authentik_password
    "environment.AUTHENTIK_POSTGRESQL__SSLMODE"      = "disable"
    "environment.AUTHENTIK_DISABLE_UPDATE_CHECK"     = "true"
    "environment.AUTHENTIK_ERROR_REPORTING__ENABLED" = "false"
  }
  authentik_server_config = {
    "limits.cpu"                               = "2"
    "limits.memory"                            = "2GiB"
    "oci.entrypoint"                           = "dumb-init -- ak server"
    "environment.AUTHENTIK_OUTPOSTS__DISCOVER" = "false"
  }
}

resource "incus_instance" "authentik" {
  depends_on = [incus_instance.postgres]

  running  = true
  type     = "container"
  name     = "authentik"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = local.authentik_image
  config   = merge(local.authentik_config, local.authentik_server_config)

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.authentik
  }

}

resource "incus_storage_volume" "blueprints" {
  lifecycle {
    prevent_destroy = true
  }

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

locals {
  authentik_worker_config = {
    "limits.cpu"                               = "2"
    "limits.memory"                            = "2GiB"
    "oci.entrypoint"                           = "dumb-init -- ak worker"
    "environment.AUTHENTIK_OUTPOSTS__DISCOVER" = "false"
    "environment.NTFY_AUTHENTIK_TOKEN"         = var.ntfy_authentik_token
    "environment.GRAFANA_CLIENT_ID"            = var.grafana_client_id
    "environment.GRAFANA_CLIENT_SECRET"        = var.grafana_client_secret
    "environment.IMMICH_CLIENT_ID"             = var.immich_client_id
    "environment.IMMICH_CLIENT_SECRET"         = var.immich_client_secret
    "environment.MAIL_ARCHIVER_CLIENT_ID"      = var.mail_archiver_client_id
    "environment.MAIL_ARCHIVER_CLIENT_SECRET"  = var.mail_archiver_client_secret
    "environment.MINIFLUX_CLIENT_ID"           = var.miniflux_client_id
    "environment.MINIFLUX_CLIENT_SECRET"       = var.miniflux_client_secret
    "environment.OMNIROUTE_CLIENT_ID"          = var.omniroute_client_id
    "environment.OMNIROUTE_CLIENT_SECRET"      = var.omniroute_client_secret
    "environment.PAPERLESS_CLIENT_ID"          = var.paperless_client_id
    "environment.PAPERLESS_CLIENT_SECRET"      = var.paperless_client_secret
    "environment.VAULTWARDEN_CLIENT_ID"        = var.vaultwarden_client_id
    "environment.VAULTWARDEN_CLIENT_SECRET"    = var.vaultwarden_client_secret
  }
}

resource "incus_instance" "authentik_worker" {
  depends_on = [incus_instance.postgres]

  running  = true
  type     = "container"
  name     = "authentik-worker"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = local.authentik_image
  config   = merge(local.authentik_config, local.authentik_worker_config)

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics["authentik-worker"]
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

}
