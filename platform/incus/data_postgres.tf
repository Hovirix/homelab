resource "incus_instance" "postgres" {
  running  = false
  type     = "container"
  name     = "postgres"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "ghcr:hovirix/postgres:18.7@sha256:1e27e239b6897e50bbb62a7bcae667e01f51e894dccb207cdbffae16d826d06f"

  config = {
    "environment.PGDATA"                 = "/var/lib/postgresql/data/pgdata"
    "environment.POSTGRES_PASSWORD_FILE" = "/run/secrets/postgres_superuser_password"
    "oci.entrypoint"                     = "docker-entrypoint.sh postgres -c config_file=/etc/postgresql/postgresql.conf"
  }

  device {
    name = "eth0"
    type = "nic"
    properties = {
      network                                = "homelab"
      name                                   = "eth0"
      "ipv4.address"                         = local.addresses["postgres"]
      "security.ipv4_filtering"              = "true"
      "security.ipv6_filtering"              = "true"
      "security.acls"                        = incus_network_acl.postgres.name
      "security.acls.default.ingress.action" = "drop"
      "security.acls.default.egress.action"  = "drop"
    }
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
    name = "secrets"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.postgres_secrets.name
      path     = "/run/secrets"
      readonly = "true"
    }
  }

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_network_acl" "postgres" {
  project = "default"
  name    = "homelab-postgres"

  ingress = [
    for rule in [{
      peer = join(",", [for name in ["miniflux", "authentik", "authentik-worker", "immich", "vaultwarden", "ntfy", "paperless", "mail-archiver", "backup-native", "grafana", "postgres-exporter"] : local.addresses[name]])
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

resource "incus_storage_volume" "postgres" {
  name    = "postgres"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

resource "incus_storage_volume" "postgres_secrets" {
  name    = "postgres-secrets"
  project = local.project
  pool    = local.pool
}

resource "incus_storage_volume" "postgres_config" {
  name    = "postgres-config"
  project = local.project
  pool    = local.pool

  dynamic "file" {
    for_each = toset(["postgresql.conf", "pg_hba.conf", "postgres-reconcile.sh"])
    content {
      target_path = "/${file.value}"
      content     = file("${path.module}/files/postgres/${file.value}")
      mode        = "0644"
    }
  }
}
