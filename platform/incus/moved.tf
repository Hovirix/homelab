moved {
  from = module.applications.module.immich.incus_network_acl.immich
  to   = incus_network_acl.immich
}

moved {
  from = module.applications.module.immich.incus_network_acl.immich_machine_learning
  to   = incus_network_acl.immich_machine_learning
}

moved {
  from = module.applications.module.immich.incus_storage_volume.immich
  to   = incus_storage_volume.immich
}

moved {
  from = module.applications.module.immich.incus_storage_volume.immich_secrets
  to   = incus_storage_volume.immich_secrets
}

moved {
  from = module.applications.module.immich.module.immich.incus_instance.this
  to   = incus_instance.immich
}

moved {
  from = module.applications.module.immich.module.immich_machine_learning.incus_instance.this
  to   = incus_instance.immich_machine_learning
}

moved {
  from = module.applications.module.mail_archiver.incus_network_acl.mail_archiver
  to   = incus_network_acl.mail_archiver
}

moved {
  from = module.applications.module.mail_archiver.incus_storage_volume.mail_archiver
  to   = incus_storage_volume.mail_archiver
}

moved {
  from = module.applications.module.mail_archiver.incus_storage_volume.mail_archiver_secrets
  to   = incus_storage_volume.mail_archiver_secrets
}

moved {
  from = module.applications.module.mail_archiver.module.mail_archiver.incus_instance.this
  to   = incus_instance.mail_archiver
}

moved {
  from = module.applications.module.miniflux.incus_network_acl.miniflux
  to   = incus_network_acl.miniflux
}

moved {
  from = module.applications.module.miniflux.incus_storage_volume.miniflux_secrets
  to   = incus_storage_volume.miniflux_secrets
}

moved {
  from = module.applications.module.miniflux.module.miniflux.incus_instance.this
  to   = incus_instance.miniflux
}

moved {
  from = module.applications.module.ntfy.incus_network_acl.ntfy
  to   = incus_network_acl.ntfy
}

moved {
  from = module.applications.module.ntfy.incus_storage_volume.ntfy_config
  to   = incus_storage_volume.ntfy_config
}

moved {
  from = module.applications.module.ntfy.incus_storage_volume.ntfy_secrets
  to   = incus_storage_volume.ntfy_secrets
}

moved {
  from = module.applications.module.ntfy.module.ntfy.incus_instance.this
  to   = incus_instance.ntfy
}

moved {
  from = module.applications.module.openclaw.incus_network_acl.openclaw
  to   = incus_network_acl.openclaw
}

moved {
  from = module.applications.module.openclaw.incus_storage_volume.openclaw
  to   = incus_storage_volume.openclaw
}

moved {
  from = module.applications.module.openclaw.module.openclaw.incus_instance.this
  to   = incus_instance.openclaw
}

moved {
  from = module.applications.module.paperless_ngx.incus_network_acl.paperless
  to   = incus_network_acl.paperless
}

moved {
  from = module.applications.module.paperless_ngx.incus_storage_volume.paperless
  to   = incus_storage_volume.paperless
}

moved {
  from = module.applications.module.paperless_ngx.incus_storage_volume.paperless_config
  to   = incus_storage_volume.paperless_config
}

moved {
  from = module.applications.module.paperless_ngx.incus_storage_volume.paperless_secrets
  to   = incus_storage_volume.paperless_secrets
}

moved {
  from = module.applications.module.paperless_ngx.module.paperless.incus_instance.this
  to   = incus_instance.paperless
}

moved {
  from = module.applications.module.vaultwarden.incus_network_acl.vaultwarden
  to   = incus_network_acl.vaultwarden
}

moved {
  from = module.applications.module.vaultwarden.incus_storage_volume.vaultwarden
  to   = incus_storage_volume.vaultwarden
}

moved {
  from = module.applications.module.vaultwarden.incus_storage_volume.vaultwarden_secrets
  to   = incus_storage_volume.vaultwarden_secrets
}

moved {
  from = module.applications.module.vaultwarden.module.vaultwarden.incus_instance.this
  to   = incus_instance.vaultwarden
}

moved {
  from = module.backup.incus_network_acl.backup_native
  to   = incus_network_acl.backup_native
}

moved {
  from = module.backup.module.borgmatic.incus_instance.this
  to   = incus_instance.borgmatic
}

moved {
  from = module.data.module.postgres.incus_network_acl.postgres
  to   = incus_network_acl.postgres
}

moved {
  from = module.data.module.postgres.incus_storage_volume.postgres
  to   = incus_storage_volume.postgres
}

moved {
  from = module.data.module.postgres.incus_storage_volume.postgres_secrets
  to   = incus_storage_volume.postgres_secrets
}

moved {
  from = module.data.module.postgres.incus_storage_volume.postgres_config
  to   = incus_storage_volume.postgres_config
}

moved {
  from = module.data.module.postgres.module.postgres.incus_instance.this
  to   = incus_instance.postgres
}

moved {
  from = module.data.module.valkey.incus_network_acl.valkey
  to   = incus_network_acl.valkey
}

moved {
  from = module.data.module.valkey.incus_storage_volume.valkey
  to   = incus_storage_volume.valkey
}

moved {
  from = module.data.module.valkey.module.valkey.incus_instance.this
  to   = incus_instance.valkey
}

moved {
  from = module.identity.module.authentik.incus_network_acl.authentik
  to   = incus_network_acl.authentik
}

moved {
  from = module.identity.module.authentik.incus_storage_volume.secrets
  to   = incus_storage_volume.secrets
}

moved {
  from = module.identity.module.authentik.incus_storage_volume.blueprints
  to   = incus_storage_volume.blueprints
}

moved {
  from = module.identity.module.authentik.incus_network_acl.authentik_worker
  to   = incus_network_acl.authentik_worker
}

moved {
  from = module.identity.module.authentik.module.server.incus_instance.this
  to   = incus_instance.authentik
}

moved {
  from = module.identity.module.authentik.module.worker.incus_instance.this
  to   = incus_instance.authentik_worker
}

moved {
  from = module.ingress.module.cloudflared.incus_network_acl.cloudflared
  to   = incus_network_acl.cloudflared
}

moved {
  from = module.ingress.module.cloudflared.incus_storage_volume.cloudflared_secrets
  to   = incus_storage_volume.cloudflared_secrets
}

moved {
  from = module.ingress.module.cloudflared.module.cloudflared.incus_instance.this
  to   = incus_instance.cloudflared
}

moved {
  from = module.ingress.module.traefik.incus_network_acl.traefik
  to   = incus_network_acl.traefik
}

moved {
  from = module.ingress.module.traefik.incus_storage_volume.traefik
  to   = incus_storage_volume.traefik
}

moved {
  from = module.ingress.module.traefik.incus_storage_volume.traefik_config
  to   = incus_storage_volume.traefik_config
}

moved {
  from = module.ingress.module.traefik.incus_storage_volume.traefik_secrets
  to   = incus_storage_volume.traefik_secrets
}

moved {
  from = module.ingress.module.traefik.module.traefik.incus_instance.this
  to   = incus_instance.traefik
}

moved {
  from = module.observability.module.alloy.incus_network_acl.alloy
  to   = incus_network_acl.alloy
}

moved {
  from = module.observability.module.alloy.incus_storage_volume.alloy_config
  to   = incus_storage_volume.alloy_config
}

moved {
  from = module.observability.module.alloy.incus_storage_volume.alloy_secrets
  to   = incus_storage_volume.alloy_secrets
}

moved {
  from = module.observability.module.alloy.module.alloy.incus_instance.this
  to   = incus_instance.alloy
}

moved {
  from = module.observability.module.grafana.incus_network_acl.grafana
  to   = incus_network_acl.grafana
}

moved {
  from = module.observability.module.grafana.incus_storage_volume.grafana
  to   = incus_storage_volume.grafana
}

moved {
  from = module.observability.module.grafana.incus_storage_volume.grafana_config
  to   = incus_storage_volume.grafana_config
}

moved {
  from = module.observability.module.grafana.incus_storage_volume.grafana_secrets
  to   = incus_storage_volume.grafana_secrets
}

moved {
  from = module.observability.module.grafana.module.grafana.incus_instance.this
  to   = incus_instance.grafana
}

moved {
  from = module.observability.module.loki.incus_network_acl.loki
  to   = incus_network_acl.loki
}

moved {
  from = module.observability.module.loki.incus_storage_volume.loki
  to   = incus_storage_volume.loki
}

moved {
  from = module.observability.module.loki.incus_storage_volume.loki_config
  to   = incus_storage_volume.loki_config
}

moved {
  from = module.observability.module.loki.module.loki.incus_instance.this
  to   = incus_instance.loki
}

moved {
  from = module.observability.module.postgres_exporter.incus_network_acl.postgres_exporter
  to   = incus_network_acl.postgres_exporter
}

moved {
  from = module.observability.module.postgres_exporter.incus_storage_volume.postgres_exporter_secrets
  to   = incus_storage_volume.postgres_exporter_secrets
}

moved {
  from = module.observability.module.postgres_exporter.module.postgres_exporter.incus_instance.this
  to   = incus_instance.postgres_exporter
}

moved {
  from = module.observability.module.valkey_exporter.incus_network_acl.valkey_exporter
  to   = incus_network_acl.valkey_exporter
}

moved {
  from = module.observability.module.valkey_exporter.module.valkey_exporter.incus_instance.this
  to   = incus_instance.valkey_exporter
}

moved {
  from = module.observability.module.victoriametrics.incus_network_acl.victoriametrics
  to   = incus_network_acl.victoriametrics
}

moved {
  from = module.observability.module.victoriametrics.incus_storage_volume.victoriametrics
  to   = incus_storage_volume.victoriametrics
}

moved {
  from = module.observability.module.victoriametrics.module.victoriametrics.incus_instance.this
  to   = incus_instance.victoriametrics
}


moved {
  from = incus_network_acl.immich
  to   = incus_network_acl.service["immich"]
}

moved {
  from = incus_network_acl.immich_machine_learning
  to   = incus_network_acl.service["immich-machine-learning"]
}

moved {
  from = incus_network_acl.mail_archiver
  to   = incus_network_acl.service["mail-archiver"]
}

moved {
  from = incus_network_acl.miniflux
  to   = incus_network_acl.service["miniflux"]
}

moved {
  from = incus_network_acl.ntfy
  to   = incus_network_acl.service["ntfy"]
}

moved {
  from = incus_network_acl.openclaw
  to   = incus_network_acl.service["openclaw"]
}

moved {
  from = incus_network_acl.paperless
  to   = incus_network_acl.service["paperless"]
}

moved {
  from = incus_network_acl.vaultwarden
  to   = incus_network_acl.service["vaultwarden"]
}

moved {
  from = incus_network_acl.backup_native
  to   = incus_network_acl.service["backup-native"]
}

moved {
  from = incus_network_acl.service["backup-native"]
  to   = incus_network_acl.service["borgmatic"]
}

moved {
  from = incus_network_acl.postgres
  to   = incus_network_acl.service["postgres"]
}

moved {
  from = incus_network_acl.valkey
  to   = incus_network_acl.service["valkey"]
}

moved {
  from = incus_network_acl.authentik
  to   = incus_network_acl.service["authentik"]
}

moved {
  from = incus_network_acl.authentik_worker
  to   = incus_network_acl.service["authentik-worker"]
}

moved {
  from = incus_network_acl.cloudflared
  to   = incus_network_acl.service["cloudflared"]
}

moved {
  from = incus_network_acl.traefik
  to   = incus_network_acl.service["traefik"]
}

moved {
  from = incus_network_acl.alloy
  to   = incus_network_acl.service["alloy"]
}

moved {
  from = incus_network_acl.grafana
  to   = incus_network_acl.service["grafana"]
}

moved {
  from = incus_network_acl.loki
  to   = incus_network_acl.service["loki"]
}

moved {
  from = incus_network_acl.postgres_exporter
  to   = incus_network_acl.service["postgres-exporter"]
}

moved {
  from = incus_network_acl.valkey_exporter
  to   = incus_network_acl.service["valkey-exporter"]
}

moved {
  from = incus_network_acl.victoriametrics
  to   = incus_network_acl.service["victoriametrics"]
}
