module "postgres_exporter" {
  source   = "../../modules/oci"
  name     = "postgres-exporter"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "docker:prometheuscommunity/postgres-exporter:v0.21.1@sha256:3b8e05a84282cd1199ad2fb6c66f362738bf4c68c1547d8f4226a34a7dd6d8d7"

  config = {
    "oci.entrypoint"                    = "/bin/postgres_exporter --collector.stat_statements --collector.stat_checkpointer"
    "environment.DATA_SOURCE_URI"       = "postgres.homelab.internal:5432/postgres?sslmode=disable"
    "environment.DATA_SOURCE_USER"      = "postgres_exporter"
    "environment.DATA_SOURCE_PASS_FILE" = "/run/secrets/postgres_exporter_password"
  }

  devices = {
    eth0 = var.network.nics["postgres-exporter"]
    secrets = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.postgres_exporter_secrets.name
        path     = "/run/secrets"
        readonly = "true"
      }
    }
  }

  depends_on = [incus_network_acl.postgres_exporter]
}

resource "incus_network_acl" "postgres_exporter" {
  project = "default"
  name    = var.network.nics["postgres-exporter"].properties["security.acls"]

  ingress = [
    for rule in [{ peer = var.network.addresses.alloy, port = "9187" }] : {
      action           = "allow"
      state            = "enabled"
      source           = rule.peer
      protocol         = "tcp"
      destination_port = rule.port
    }
  ]

  egress = [
    for rule in [{ peer = var.network.addresses.postgres, port = "5432", protocol = "tcp" }] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}
