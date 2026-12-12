resource "incus_instance" "postgres" {
  running  = true
  type     = "container"
  name     = "postgres"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "ghcr:hovirix/postgres:18.7@sha256:e26e4a4233f3f918cddb7eefee5d8563952fddb705c4d9085ae83dce959e896b"

  config = {
    "limits.cpu"                                  = "4"
    "limits.memory"                               = "4GiB"
    "environment.PGDATA"                          = "/var/lib/postgresql/data/pgdata"
    "environment.POSTGRES_PASSWORD"               = var.postgres_superuser_password
    "environment.POSTGRES_AUTHENTIK_PASSWORD"     = var.postgres_authentik_password
    "environment.POSTGRES_GRAFANA_PASSWORD"       = var.postgres_grafana_password
    "environment.POSTGRES_IMMICH_PASSWORD"        = var.postgres_immich_password
    "environment.POSTGRES_MINIFLUX_PASSWORD"      = var.postgres_miniflux_password
    "environment.POSTGRES_NTFY_PASSWORD"          = var.postgres_ntfy_password
    "environment.POSTGRES_MAIL_ARCHIVER_PASSWORD" = var.postgres_mail_archiver_password
    "environment.POSTGRES_PAPERLESS_PASSWORD"     = var.paperless_db_password
    "environment.POSTGRES_VAULTWARDEN_PASSWORD"   = var.postgres_vaultwarden_password
    "environment.POSTGRES_EXPORTER_PASSWORD"      = var.postgres_exporter_password
    "oci.entrypoint"                              = "docker-entrypoint.sh postgres -c config_file=/etc/postgresql/postgresql.conf"
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.postgres
  }

  device {
    name = "data"
    type = "disk"
    properties = {
      pool   = local.pool
      source = incus_storage_volume.postgres.name
      path   = "/var/lib/postgresql/data"
    }
  }

  device {
    name = "config"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.postgres_config.name
      path     = "/etc/postgresql"
      readonly = "true"
    }
  }

  device {
    name = "initdb"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = "${incus_storage_volume.postgres_config.name}/initdb"
      path     = "/docker-entrypoint-initdb.d"
      readonly = "true"
    }
  }

}

resource "incus_storage_volume" "postgres" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "postgres"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}


resource "incus_storage_volume" "postgres_config" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "postgres-config"
  project = local.project
  pool    = local.pool

  dynamic "file" {
    for_each = toset(["postgresql.conf", "pg_hba.conf"])
    content {
      target_path = "/${file.value}"
      content     = file("${path.module}/files/postgres/${file.value}")
      mode        = "0644"
    }
  }

  file {
    target_path = "/postgres-reconcile.sh"
    content     = file("${path.module}/files/postgres/initdb/postgres-reconcile.sh")
    mode        = "0644"
  }

  file {
    target_path        = "/initdb/initialize.sh"
    content            = file("${path.module}/files/postgres/initdb/initialize.sh")
    mode               = "0755"
    create_directories = true
    directory_mode     = "0755"
  }
}
