resource "incus_instance" "omniroute" {
  running  = true
  type     = "container"
  name     = "omniroute"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "ghcr:cheaper-inference/omniroute:3.8.55-bun@sha256:a24e332b0f3b4d56851369bf44f0226606b59a62380f578b64bb979360f26254"

  config = {
    "limits.cpu"                                        = "2"
    "limits.memory"                                     = "2GiB"
    "oci.entrypoint"                                    = "bun /etc/omniroute-start.mjs"
    "environment.HOSTNAME"                              = "0.0.0.0"
    "environment.NEXT_PUBLIC_BASE_URL"                  = "https://omniroute.hovirix.dev"
    "environment.AUTH_COOKIE_SECURE"                    = "true"
    "environment.REQUIRE_API_KEY"                       = "true"
    "environment.OMNIROUTE_OIDC_DISABLE_PASSWORD_LOGIN" = "true"
    "environment.INITIAL_PASSWORD"                      = var.omniroute_initial_password
    "environment.OMNIROUTE_CLIENT_ID"                   = var.omniroute_client_id
    "environment.OMNIROUTE_CLIENT_SECRET"               = var.omniroute_client_secret
    "environment.JWT_SECRET"                            = var.omniroute_jwt_secret
    "environment.API_KEY_SECRET"                        = var.omniroute_api_key_secret
    "environment.STORAGE_ENCRYPTION_KEY"                = var.omniroute_storage_encryption_key
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.omniroute
  }

  device {
    name = "data"
    type = "disk"
    properties = {
      pool   = local.pool
      source = incus_storage_volume.omniroute.name
      path   = "/app/data"
    }
  }

  device {
    name = "config"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = "${incus_storage_volume.omniroute_config.name}/start.mjs"
      path     = "/etc/omniroute-start.mjs"
      readonly = "true"
    }
  }
}

resource "incus_storage_volume" "omniroute" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "omniroute"
  project = local.project
  pool    = local.pool

  config = {
    "initial.uid"        = "1000"
    "initial.gid"        = "1000"
    "initial.mode"       = "700"
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }
}

resource "incus_storage_volume" "omniroute_config" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "omniroute-config"
  project = local.project
  pool    = local.pool

  file {
    target_path = "/start.mjs"
    content     = file("${path.module}/files/omniroute/start.mjs")
    mode        = "0444"
  }
}
