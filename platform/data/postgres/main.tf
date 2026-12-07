module "postgres" {
  source   = "../../modules/oci"
  name     = "postgres"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "ghcr:hovirix/postgres:18.7@sha256:1e27e239b6897e50bbb62a7bcae667e01f51e894dccb207cdbffae16d826d06f"

  config = {
    "environment.PGDATA"                 = "/var/lib/postgresql/data/pgdata"
    "environment.POSTGRES_PASSWORD_FILE" = "/run/secrets/postgres_superuser_password"
    "oci.entrypoint"                     = "docker-entrypoint.sh postgres -c config_file=/etc/postgresql/postgresql.conf"
  }

  devices = {
    eth0 = var.network.nics.postgres
    data = {
      type = "disk"
      properties = {
        pool   = var.platform.pool
        source = incus_storage_volume.postgres.name
        path   = "/var/lib/postgresql/data"
      }
    }
    config = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.postgres_config.name
        path     = "/etc/postgresql"
        readonly = "true"
      }
    }
    secrets = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.postgres_secrets.name
        path     = "/run/secrets"
        readonly = "true"
      }
    }
  }

  depends_on = [incus_network_acl.postgres]
}

resource "incus_network_acl" "postgres" {
  project = "default"
  name    = var.network.nics.postgres.properties["security.acls"]

  ingress = [
    for rule in [{
      peer = join(",", [for name in ["miniflux", "authentik", "authentik-worker", "immich", "vaultwarden", "ntfy", "paperless", "mail-archiver", "backup-native", "grafana", "postgres-exporter"] : var.network.addresses[name]])
      port = "5432"
      }] : {
      action           = "allow"
      state            = "enabled"
      source           = rule.peer
      protocol         = "tcp"
      destination_port = rule.port
    }
  ]
}
