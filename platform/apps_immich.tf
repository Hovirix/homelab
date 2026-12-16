resource "incus_instance" "immich" {
  depends_on = [incus_instance.postgres]

  running  = true
  type     = "container"
  name     = "immich"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "ghcr:immich-app/immich-server:v3.4.3@sha256:28d427a66d98fd2812211fb596639eab213d3450472b458601cf8de8d2e81440"

  config = {
    "limits.cpu"                           = "4"
    "limits.memory"                        = "4GiB"
    "environment.DB_HOSTNAME"              = "postgres.homelab.internal"
    "environment.DB_USERNAME"              = "immich"
    "environment.DB_DATABASE_NAME"         = "immich"
    "environment.DB_PASSWORD"              = var.postgres_immich_password
    "environment.DB_VECTOR_EXTENSION"      = "vectorchord"
    "environment.REDIS_HOSTNAME"           = "valkey.homelab.internal"
    "environment.REDIS_DBINDEX"            = "1"
    "environment.IMMICH_CONFIG_FILE"       = "/etc/immich/config.json"
    "environment.IMMICH_ALLOW_SETUP"       = "false"
    "environment.IMMICH_TELEMETRY_INCLUDE" = "all"
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.immich
  }

  device {
    name = "data"
    type = "disk"
    properties = {
      pool   = local.pool
      source = incus_storage_volume.immich["immich"].name
      path   = "/data"
    }
  }

  device {
    name = "config"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.immich_config.name
      path     = "/etc/immich"
      readonly = "true"
    }
  }

}

resource "incus_instance" "immich_machine_learning" {
  running  = true
  type     = "container"
  name     = "immich-machine-learning"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "ghcr:immich-app/immich-machine-learning:v3.4.3@sha256:a8a8c972335745250e80b45d4bbaa5f011c3d66f17729f4ecb0ce9147d07525d"
  config = {
    "limits.cpu"                                  = "4"
    "limits.memory"                               = "4GiB"
    "environment.MACHINE_LEARNING_MODEL_REVISION" = "v2"
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics["immich-machine-learning"]
  }

  device {
    name = "cache"
    type = "disk"
    properties = {
      pool   = local.pool
      source = incus_storage_volume.immich["immich-model-cache"].name
      path   = "/cache"
    }
  }

}

resource "incus_storage_volume" "immich" {
  lifecycle {
    prevent_destroy = true
  }

  for_each = toset(["immich", "immich-model-cache"])
  name     = each.key
  project  = local.project
  pool     = local.pool

  config = each.key == "immich" ? {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  } : {}

}


resource "incus_storage_volume" "immich_config" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "immich-config"
  project = local.project
  pool    = local.pool

  file {
    target_path = "/config.json"
    content = jsonencode({
      oauth = {
        enabled      = true
        autoLaunch   = true
        autoRegister = true
        issuerUrl    = "https://authentik.hovirix.dev/application/o/immich/"
        clientId     = var.immich_client_id
        clientSecret = var.immich_client_secret
        scope        = "openid email profile immich"
        roleClaim    = "immich_role"
        buttonText   = "Login with Authentik"
      }
      passwordLogin   = { enabled = false }
      backup          = { database = { enabled = false } }
      server          = { externalDomain = "https://immich.hovirix.dev" }
      machineLearning = { urls = ["http://immich-machine-learning.homelab.internal:3003"] }
    })
    mode = "0400"
  }
}
