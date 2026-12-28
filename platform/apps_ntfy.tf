resource "incus_instance" "ntfy" {
  depends_on = [incus_instance.postgres]

  running  = true
  type     = "container"
  name     = "ntfy"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:binwiederhier/ntfy:v2.40.0@sha256:d8d5029228fea8cbb61feb0b1e1cc83d4efbf883912adf2c89faeb76cc8ea757"

  config = {
    "limits.cpu"                           = "1"
    "limits.memory"                        = "256MiB"
    "oci.entrypoint"                       = "ntfy serve"
    "oci.uid"                              = "1000"
    "oci.gid"                              = "1000"
    "environment.NTFY_BASE_URL"            = "https://ntfy.hovirix.dev"
    "environment.NTFY_LISTEN_HTTP"         = ":8080"
    "environment.NTFY_BEHIND_PROXY"        = "true"
    "environment.NTFY_DATABASE_URL"        = var.ntfy_database_url
    "environment.NTFY_UPSTREAM_BASE_URL"   = "https://ntfy.sh"
    "environment.NTFY_ENABLE_LOGIN"        = "true"
    "environment.NTFY_REQUIRE_LOGIN"       = "true"
    "environment.NTFY_AUTH_DEFAULT_ACCESS" = "deny-all"
    "environment.NTFY_AUTH_USERS"          = "reader:${var.ntfy_reader_hash}:user,grafana:${var.ntfy_grafana_hash}:user,authentik:${var.ntfy_authentik_hash}:user,hermes:${var.ntfy_hermes_hash}:user"
    "environment.NTFY_AUTH_ACCESS"         = "grafana:grafana:wo,authentik:authentik:wo,hermes:hermes:rw,reader:grafana:ro,reader:authentik:ro,reader:hermes:ro"
    "environment.NTFY_AUTH_TOKENS"         = "grafana:${var.ntfy_grafana_token},authentik:${var.ntfy_authentik_token},hermes:${var.ntfy_hermes_token}"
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

