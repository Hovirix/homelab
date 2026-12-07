resource "incus_instance" "ntfy" {
  running  = false
  type     = "container"
  name     = "ntfy"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:binwiederhier/ntfy:v2.38.3@sha256:874299b207a9815e7a0cf551b3a094241db7604fa2d274bbd86f569154b6ea51"

  config = {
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
    "environment.NTFY_READER_PASSWORD"        = ""
    "environment.NTFY_GRAFANA_TOKEN"          = ""
    "environment.NTFY_AUTHENTIK_TOKEN"        = ""
    "environment.NTFY_WEB_PUSH_PUBLIC_KEY"    = yamldecode(var.ntfy_web_push_keys)["web-push-public-key"]
    "environment.NTFY_WEB_PUSH_PRIVATE_KEY"   = yamldecode(var.ntfy_web_push_keys)["web-push-private-key"]
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.ntfy
  }

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_storage_volume" "ntfy_config" {
  name    = "ntfy-config"
  project = local.project
  pool    = local.pool

}

resource "incus_storage_volume" "ntfy_secrets" {
  name    = "ntfy-secrets"
  project = local.project
  pool    = local.pool
}
