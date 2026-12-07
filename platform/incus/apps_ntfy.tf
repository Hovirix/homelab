resource "incus_instance" "ntfy" {
  running  = false
  type     = "container"
  name     = "ntfy"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:binwiederhier/ntfy:v2.38.3@sha256:874299b207a9815e7a0cf551b3a094241db7604fa2d274bbd86f569154b6ea51"

  config = {
    "oci.entrypoint"                          = "/bin/sh /etc/ntfy/start.sh"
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
  }

  device {
    name = "eth0"
    type = "nic"
    properties = {
      network                                = "homelab"
      name                                   = "eth0"
      "ipv4.address"                         = local.addresses["ntfy"]
      "security.ipv4_filtering"              = "true"
      "security.ipv6_filtering"              = "true"
      "security.acls"                        = incus_network_acl.ntfy.name
      "security.acls.default.ingress.action" = "drop"
      "security.acls.default.egress.action"  = "drop"
    }
  }

  device {
    name = "config"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.ntfy_config.name
      path     = "/etc/ntfy"
      readonly = "true"
    }
  }

  device {
    name = "secrets"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.ntfy_secrets.name
      path     = "/run/secrets"
      readonly = "true"
    }
  }

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_network_acl" "ntfy" {
  project = "default"
  name    = "homelab-ntfy"

  ingress = [
    for rule in [{ peer = local.addresses.traefik, port = "8080" }] : {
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

resource "incus_storage_volume" "ntfy_config" {
  name    = "ntfy-config"
  project = local.project
  pool    = local.pool

  file {
    target_path = "/start.sh"
    content     = file("${path.module}/files/ntfy/start.sh")
    mode        = "0555"
  }
}

resource "incus_storage_volume" "ntfy_secrets" {
  name    = "ntfy-secrets"
  project = local.project
  pool    = local.pool
}
