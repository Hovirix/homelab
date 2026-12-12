resource "incus_instance" "ntfy" {
  depends_on = [incus_instance.postgres]

  running  = true
  type     = "container"
  name     = "ntfy"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:binwiederhier/ntfy:v2.38.4@sha256:921f9adcb8687d2e72904519b572f7dafdcba51fc37984d0df5466c88ec15559"

  config = {
    "limits.cpu"                              = "1"
    "limits.memory"                           = "256MiB"
    "oci.entrypoint"                          = "ntfy serve"
    "oci.uid"                                 = "1000"
    "oci.gid"                                 = "1000"
    "environment.NTFY_BASE_URL"               = "https://ntfy.hovirix.dev"
    "environment.NTFY_LISTEN_HTTP"            = ":8080"
    "environment.NTFY_AUTH_DEFAULT_ACCESS"    = "deny-all"
    "environment.NTFY_AUTH_ACCESS"            = "grafana:grafana:wo,authentik:authentik:wo,reader:grafana:ro,reader:authentik:ro"
    "environment.NTFY_ENABLE_LOGIN"           = "true"
    "environment.NTFY_REQUIRE_LOGIN"          = "true"
    "environment.NTFY_ENABLE_SIGNUP"          = "false"
    "environment.NTFY_ENABLE_RESERVATIONS"    = "false"
    "environment.NTFY_BEHIND_PROXY"           = "true"
    "environment.NTFY_CACHE_DURATION"         = "72h"
    "environment.NTFY_UPSTREAM_BASE_URL"      = "https://ntfy.sh"
    "environment.NTFY_WEB_PUSH_EMAIL_ADDRESS" = "homelab@hovirix.dev"
    "environment.NTFY_DATABASE_URL"           = var.ntfy_database_url
    "environment.NTFY_AUTH_USERS"             = "reader:${var.ntfy_reader_hash}:user,grafana:${var.ntfy_grafana_hash}:user,authentik:${var.ntfy_authentik_hash}:user"
    "environment.NTFY_AUTH_TOKENS"            = "grafana:${var.ntfy_grafana_token},authentik:${var.ntfy_authentik_token}"
    "environment.NTFY_WEB_PUSH_PUBLIC_KEY"    = yamldecode(var.ntfy_web_push_keys)["web-push-public-key"]
    "environment.NTFY_WEB_PUSH_PRIVATE_KEY"   = yamldecode(var.ntfy_web_push_keys)["web-push-private-key"]
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.ntfy
  }

}

resource "incus_storage_volume" "ntfy_config" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "ntfy-config"
  project = local.project
  pool    = local.pool

}

