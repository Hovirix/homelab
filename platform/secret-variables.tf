variable "authentik_secret_key" {
  type      = string
  sensitive = true
}

variable "borg_passphrase" {
  type      = string
  sensitive = true
}

variable "cloudflared_tunnel_token" {
  type      = string
  sensitive = true
}

variable "grafana_admin_password" {
  type      = string
  sensitive = true
}

variable "grafana_client_id" {
  type      = string
  sensitive = true
}

variable "grafana_client_secret" {
  type      = string
  sensitive = true
}

variable "hetzner_storage_metrics_token" {
  type      = string
  sensitive = true
}

variable "hetzner_storage_box_password" {
  type      = string
  sensitive = true
}

variable "immich_client_id" {
  type      = string
  sensitive = true
}

variable "immich_client_secret" {
  type      = string
  sensitive = true
}

variable "incus_metrics_cert" {
  type      = string
  sensitive = true
}

variable "incus_metrics_key" {
  type      = string
  sensitive = true
}

variable "mail_archiver_admin_email" {
  type      = string
  sensitive = true
}

variable "mail_archiver_admin_user" {
  type      = string
  sensitive = true
}

variable "mail_archiver_admin_password" {
  type      = string
  sensitive = true
}

variable "mail_archiver_client_id" {
  type      = string
  sensitive = true
}

variable "mail_archiver_client_secret" {
  type      = string
  sensitive = true
}

variable "mail_archiver_encryption_key" {
  type      = string
  sensitive = true
}

variable "miniflux_client_id" {
  type      = string
  sensitive = true
}

variable "miniflux_client_secret" {
  type      = string
  sensitive = true
}

variable "miniflux_database_url" {
  type      = string
  sensitive = true
}

variable "ntfy_authentik_token" {
  type      = string
  sensitive = true
}

variable "ntfy_database_url" {
  type      = string
  sensitive = true
}

variable "ntfy_grafana_token" {
  type      = string
  sensitive = true
}

variable "ntfy_reader_hash" {
  type      = string
  sensitive = true
}

variable "ntfy_grafana_hash" {
  type      = string
  sensitive = true
}

variable "ntfy_authentik_hash" {
  type      = string
  sensitive = true
}

variable "ntfy_web_push_keys" {
  type      = string
  sensitive = true
}

variable "omniroute_api_key_secret" {
  type      = string
  sensitive = true
}

variable "omniroute_client_id" {
  type      = string
  sensitive = true
}

variable "omniroute_client_secret" {
  type      = string
  sensitive = true
}

variable "omniroute_initial_password" {
  type      = string
  sensitive = true
}

variable "omniroute_jwt_secret" {
  type      = string
  sensitive = true
}

variable "omniroute_storage_encryption_key" {
  type      = string
  sensitive = true
}

variable "paperless_admin_email" {
  type      = string
  sensitive = true
}

variable "paperless_admin_password" {
  type      = string
  sensitive = true
}

variable "paperless_admin_user" {
  type      = string
  sensitive = true
}

variable "paperless_client_id" {
  type      = string
  sensitive = true
}

variable "paperless_client_secret" {
  type      = string
  sensitive = true
}

variable "paperless_db_password" {
  type      = string
  sensitive = true
}

variable "paperless_secret_key" {
  type      = string
  sensitive = true
}

variable "postgres_authentik_password" {
  type      = string
  sensitive = true
}

variable "postgres_exporter_password" {
  type      = string
  sensitive = true
}

variable "postgres_grafana_password" {
  type      = string
  sensitive = true
}

variable "postgres_immich_password" {
  type      = string
  sensitive = true
}

variable "postgres_mail_archiver_password" {
  type      = string
  sensitive = true
}

variable "postgres_miniflux_password" {
  type      = string
  sensitive = true
}

variable "postgres_ntfy_password" {
  type      = string
  sensitive = true
}

variable "postgres_superuser_password" {
  type      = string
  sensitive = true
}

variable "postgres_vaultwarden_password" {
  type      = string
  sensitive = true
}

variable "traefik_cf_dns_api_token" {
  type      = string
  sensitive = true
}

variable "vaultwarden_client_id" {
  type      = string
  sensitive = true
}

variable "vaultwarden_client_secret" {
  type      = string
  sensitive = true
}

variable "vaultwarden_database_url" {
  type      = string
  sensitive = true
}
