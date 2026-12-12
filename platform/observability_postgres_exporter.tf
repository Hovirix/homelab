resource "incus_instance" "postgres_exporter" {
  depends_on = [incus_instance.postgres]

  running  = true
  type     = "container"
  name     = "postgres-exporter"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:prometheuscommunity/postgres-exporter:v0.21.1@sha256:3b8e05a84282cd1199ad2fb6c66f362738bf4c68c1547d8f4226a34a7dd6d8d7"

  config = {
    "limits.cpu"                   = "1"
    "limits.memory"                = "128MiB"
    "oci.entrypoint"               = "/bin/postgres_exporter --collector.stat_statements --collector.stat_checkpointer"
    "environment.DATA_SOURCE_URI"  = "postgres.homelab.internal:5432/postgres?sslmode=disable"
    "environment.DATA_SOURCE_USER" = "postgres_exporter"
    "environment.DATA_SOURCE_PASS" = var.postgres_exporter_password
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics["postgres-exporter"]
  }

}

