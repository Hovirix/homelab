resource "incus_instance" "immich" {
  depends_on = [incus_instance.postgres]

  running  = true
  type     = "container"
  name     = "immich"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "ghcr:immich-app/immich-server:v3.4.2@sha256:fc880c1bf665b4aab1e74c15e56ab871225989cd546536e6b77e771869af06bd"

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
  image    = "ghcr:immich-app/immich-machine-learning:v3.4.2@sha256:739405742a79bd7447227c553bb62ed5491aa36acf00bc667af7f9c93b6fae91"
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
