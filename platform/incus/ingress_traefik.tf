resource "incus_instance" "traefik" {
  running  = false
  type     = "container"
  name     = "traefik"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:library/traefik:v3.8@sha256:00c9734983e74ae35a1fc18eaee9e9da13f3dde95c4e45b3b8c3b60e0dbd2d17"

  config = {
    "environment.CF_DNS_API_TOKEN_FILE" = "/run/secrets/traefik_cf_dns_api_token"
    "oci.gid"                           = "984"
  }

  device {
    name = "eth0"
    type = "nic"
    properties = {
      network                                = "homelab"
      name                                   = "eth0"
      "ipv4.address"                         = local.addresses["traefik"]
      "security.ipv4_filtering"              = "true"
      "security.ipv6_filtering"              = "true"
      "security.acls"                        = incus_network_acl.traefik.name
      "security.acls.default.ingress.action" = "drop"
      "security.acls.default.egress.action"  = "drop"
    }
  }

  device {
    name = "config"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.traefik_config.name
      path     = "/etc/traefik"
      readonly = "true"
    }
  }

  device {
    name = "data"
    type = "disk"
    properties = {
      pool   = local.pool
      source = incus_storage_volume.traefik.name
      path   = "/letsencrypt"
    }
  }

  device {
    name = "secrets"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.traefik_secrets.name
      path     = "/run/secrets"
      readonly = "true"
    }
  }

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_network_acl" "traefik" {
  project = "default"
  name    = "homelab-traefik"

  ingress = [
    for rule in [
      { peer = local.addresses.cloudflared, port = "443" },
      { peer = "10.100.0.1", port = "443" },
      { peer = local.addresses.alloy, port = "8082" },
      ] : {
      action           = "allow"
      state            = "enabled"
      source           = rule.peer
      protocol         = "tcp"
      destination_port = rule.port
    }
  ]

  egress = [
    for rule in [
      { peer = local.addresses.miniflux, port = "8080", protocol = "tcp" },
      { peer = local.addresses.authentik, port = "9000", protocol = "tcp" },
      { peer = local.addresses.immich, port = "2283", protocol = "tcp" },
      { peer = local.addresses.vaultwarden, port = "80", protocol = "tcp" },
      { peer = local.addresses.ntfy, port = "8080", protocol = "tcp" },
      { peer = local.addresses.paperless, port = "8000", protocol = "tcp" },
      { peer = local.addresses["mail-archiver"], port = "5000", protocol = "tcp" },
      { peer = local.addresses.openclaw, port = "18789", protocol = "tcp" },
      { peer = local.addresses.grafana, port = "3000", protocol = "tcp" },
      { peer = local.addresses.loki, port = "3100", protocol = "tcp" },
      { peer = local.internet, port = "443", protocol = "tcp" },
      # ACME checks TXT records directly against authoritative nameservers.
      { peer = local.internet, port = "53", protocol = "udp" },
      { peer = local.internet, port = "53", protocol = "tcp" },
      ] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}

resource "incus_storage_volume" "traefik" {
  name    = "traefik"
  project = local.project
  pool    = local.pool

  config = {
    "snapshots.schedule" = "@hourly"
    "snapshots.expiry"   = "7d"
  }

}

resource "incus_storage_volume" "traefik_config" {
  name    = "traefik-config"
  project = local.project
  pool    = local.pool

  dynamic "file" {
    for_each = toset(["traefik.yml", "routes.yml"])
    content {
      target_path = "/${file.value}"
      content     = file("${path.module}/files/traefik/${file.value}")
      mode        = "0644"
    }
  }
}

resource "incus_storage_volume" "traefik_secrets" {
  name    = "traefik-secrets"
  project = local.project
  pool    = local.pool
}
