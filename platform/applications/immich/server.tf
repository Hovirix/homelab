module "immich" {
  source   = "../../modules/oci"
  name     = "immich"
  project  = var.platform.project
  profiles = var.platform.profiles
  image    = "ghcr:immich-app/immich-server:v3.3.6@sha256:e1981983b1c13f6024b57d72e7ecae3342eed1581201ab09fb248932d86c593a"

  config = {
    "environment.DB_HOSTNAME"              = "postgres.homelab.internal"
    "environment.DB_USERNAME"              = "immich"
    "environment.DB_DATABASE_NAME"         = "immich"
    "environment.DB_PASSWORD_FILE"         = "/run/secrets/postgres_immich_password"
    "environment.DB_VECTOR_EXTENSION"      = "vectorchord"
    "environment.REDIS_HOSTNAME"           = "valkey.homelab.internal"
    "environment.REDIS_DBINDEX"            = "1"
    "environment.IMMICH_CONFIG_FILE"       = "/run/secrets/immich_config"
    "environment.IMMICH_ALLOW_SETUP"       = "false"
    "environment.IMMICH_TELEMETRY_INCLUDE" = "all"
  }

  devices = {
    eth0 = var.network.nics.immich
    data = {
      type = "disk"
      properties = {
        pool   = var.platform.pool
        source = incus_storage_volume.immich["immich"].name
        path   = "/data"
      }
    }
    secrets = {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = incus_storage_volume.immich_secrets.name
        path     = "/run/secrets"
        readonly = "true"
      }
    }
  }

  depends_on = [incus_network_acl.immich]
}

resource "incus_network_acl" "immich" {
  project = "default"
  name    = var.network.nics.immich.properties["security.acls"]

  ingress = [
    for rule in [{ peer = var.network.addresses.traefik, port = "2283" }] : {
      action           = "allow"
      state            = "enabled"
      source           = rule.peer
      protocol         = "tcp"
      destination_port = rule.port
    }
  ]

  egress = [
    for rule in [
      { peer = var.network.addresses.postgres, port = "5432", protocol = "tcp" },
      { peer = var.network.addresses.valkey, port = "6379", protocol = "tcp" },
      { peer = var.network.addresses["immich-machine-learning"], port = "3003", protocol = "tcp" },
      { peer = var.network.internet, port = "443", protocol = "tcp" },
      ] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}
