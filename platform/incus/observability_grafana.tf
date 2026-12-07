resource "incus_instance" "grafana" {
  running  = false
  type     = "container"
  name     = "grafana"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:grafana/grafana:13.3.2@sha256:81556409ba48b2b922e0adb69a2511337d8ba7578f11962eefa6149a2d815101"

  config = {
    "oci.entrypoint"                                               = "/bin/sh /etc/homelab/ntfy-start.sh"
    "environment.GF_PATHS_PROVISIONING"                            = "/etc/homelab/provisioning"
    "environment.GF_DATABASE_TYPE"                                 = "postgres"
    "environment.GF_DATABASE_HOST"                                 = "postgres.homelab.internal:5432"
    "environment.GF_DATABASE_NAME"                                 = "grafana"
    "environment.GF_DATABASE_USER"                                 = "grafana"
    "environment.GF_DATABASE_PASSWORD__FILE"                       = "/run/secrets/postgres_grafana_password"
    "environment.GF_SERVER_ROOT_URL"                               = "https://grafana.hovirix.dev"
    "environment.GF_DASHBOARDS_DEFAULT_HOME_DASHBOARD_PATH"        = "/etc/homelab/dashboards/platform.json"
    "environment.GF_PLUGINS_PREINSTALL_SYNC"                       = "yesoreyeram-infinity-datasource@4.1.6"
    "environment.GF_SECURITY_ADMIN_PASSWORD__FILE"                 = "/run/secrets/grafana_admin_password"
    "environment.GF_AUTH_DISABLE_LOGIN_FORM"                       = "true"
    "environment.GF_AUTH_OAUTH_AUTO_LOGIN"                         = "true"
    "environment.GF_AUTH_GENERIC_OAUTH_ENABLED"                    = "true"
    "environment.GF_AUTH_GENERIC_OAUTH_NAME"                       = "authentik"
    "environment.GF_AUTH_GENERIC_OAUTH_CLIENT_ID__FILE"            = "/run/secrets/grafana_client_id"
    "environment.GF_AUTH_GENERIC_OAUTH_CLIENT_SECRET__FILE"        = "/run/secrets/grafana_client_secret"
    "environment.GF_AUTH_GENERIC_OAUTH_AUTH_URL"                   = "https://authentik.hovirix.dev/application/o/authorize/"
    "environment.GF_AUTH_GENERIC_OAUTH_TOKEN_URL"                  = "https://authentik.hovirix.dev/application/o/token/"
    "environment.GF_AUTH_GENERIC_OAUTH_API_URL"                    = "https://authentik.hovirix.dev/application/o/userinfo/"
    "environment.GF_AUTH_GENERIC_OAUTH_SCOPES"                     = "openid profile email entitlements"
    "environment.GF_AUTH_SIGNOUT_REDIRECT_URL"                     = "https://authentik.hovirix.dev/application/o/grafana/end-session/"
    "environment.GF_AUTH_GENERIC_OAUTH_USE_PKCE"                   = "true"
    "environment.GF_AUTH_GENERIC_OAUTH_ROLE_ATTRIBUTE_PATH"        = "contains(groups[*], 'grafana-admins') && 'GrafanaAdmin' || 'Viewer'"
    "environment.GF_AUTH_GENERIC_OAUTH_ALLOW_ASSIGN_GRAFANA_ADMIN" = "true"
    "environment.GF_SMTP_ENABLED"                                  = "false"
  }

  device {
    name = "eth0"
    type = "nic"
    properties = {
      network                                = "homelab"
      name                                   = "eth0"
      "ipv4.address"                         = local.addresses["grafana"]
      "security.ipv4_filtering"              = "true"
      "security.ipv6_filtering"              = "true"
      "security.acls"                        = incus_network_acl.grafana.name
      "security.acls.default.ingress.action" = "drop"
      "security.acls.default.egress.action"  = "drop"
    }
  }

  device {
    name = "data"
    type = "disk"
    properties = {
      pool   = local.pool
      source = incus_storage_volume.grafana.name
      path   = "/var/lib/grafana"
    }
  }

  device {
    name = "config"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.grafana_config.name
      path     = "/etc/homelab"
      readonly = "true"
    }
  }

  device {
    name = "secrets"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.grafana_secrets.name
      path     = "/run/secrets"
      readonly = "true"
    }
  }

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_network_acl" "grafana" {
  project = "default"
  name    = "homelab-grafana"

  ingress = [
    for rule in [{ peer = join(",", [local.addresses.traefik, local.addresses.alloy]), port = "3000" }] : {
      action           = "allow"
      state            = "enabled"
      source           = rule.peer
      protocol         = "tcp"
      destination_port = rule.port
    }
  ]

  egress = [
    for rule in [
      { peer = local.addresses.postgres, port = "5432", protocol = "tcp" },
      { peer = local.addresses.victoriametrics, port = "8428", protocol = "tcp" },
      { peer = local.addresses.loki, port = "3100", protocol = "tcp" },
      { peer = local.addresses.ntfy, port = "8080", protocol = "tcp" },
      { peer = local.internet, port = "443", protocol = "tcp" },
      ] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}

resource "incus_storage_volume" "grafana" {
  name    = "grafana"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

resource "incus_storage_volume" "grafana_config" {
  name    = "grafana-config"
  project = local.project
  pool    = local.pool

  dynamic "file" {
    for_each = fileset("${path.module}/files/grafana", "{dashboards/*,provisioning/datasources.yml,provisioning/dashboards/*,ntfy-start.sh}")
    content {
      target_path = "/${file.value}"
      content = replace(
        replace(
          replace(file("${path.module}/files/grafana/${file.value}"), "/etc/grafana/dashboards", "/etc/homelab/dashboards"),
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
  project = local.project
  pool    = local.pool
}
