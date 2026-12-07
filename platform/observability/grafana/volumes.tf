resource "incus_storage_volume" "grafana" {
  name    = "grafana"
  project = var.platform.project
  pool    = var.platform.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

resource "incus_storage_volume" "grafana_config" {
  name    = "grafana-config"
  project = var.platform.project
  pool    = var.platform.pool

  dynamic "file" {
    for_each = fileset("${path.module}/configs", "{dashboards/*,provisioning/datasources.yml,provisioning/dashboards/*,ntfy-start.sh}")
    content {
      target_path = "/${file.value}"
      content = replace(
        replace(
          replace(file("${path.module}/configs/${file.value}"), "/etc/grafana/dashboards", "/etc/homelab/dashboards"),
          "http://loki:3100", "http://loki.homelab.internal:3100"
        ),
        "http://victoriametrics:8428", "http://victoriametrics.homelab.internal:8428"
      )
      mode               = file.value == "ntfy-start.sh" ? "0555" : "0644"
      create_directories = true
    }
  }
}

resource "incus_storage_volume" "grafana_secrets" {
  name    = "grafana-secrets"
  project = var.platform.project
  pool    = var.platform.pool
}
