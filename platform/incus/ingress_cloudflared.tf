resource "incus_instance" "cloudflared" {
  running  = false
  type     = "container"
  name     = "cloudflared"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:cloudflare/cloudflared:2026.12.0@sha256:cfe98613e211b393c5dd7dfd7adc4d302a16d87d7601b5f193edf343cc1e0254"

  config = {
    "oci.entrypoint" = "cloudflared tunnel --no-autoupdate --metrics 0.0.0.0:2000 run --token-file /run/secrets/cloudflared_tunnel_token"
  }

  device {
    name = "eth0"
    type = "nic"
    properties = {
      network                                = "homelab"
      name                                   = "eth0"
      "ipv4.address"                         = local.addresses["cloudflared"]
      "security.ipv4_filtering"              = "true"
      "security.ipv6_filtering"              = "true"
      "security.acls"                        = incus_network_acl.cloudflared.name
      "security.acls.default.ingress.action" = "drop"
      "security.acls.default.egress.action"  = "drop"
    }
  }

  device {
    name = "secrets"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.cloudflared_secrets.name
      path     = "/run/secrets"
      readonly = "true"
    }
  }

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_network_acl" "cloudflared" {
  project = "default"
  name    = "homelab-cloudflared"

  egress = [
    for rule in [
      { peer = local.addresses.traefik, port = "443", protocol = "tcp" },
      { peer = local.internet, port = "443,7844", protocol = "tcp" },
      { peer = local.internet, port = "7844", protocol = "udp" },
      ] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
}

resource "incus_storage_volume" "cloudflared_secrets" {
  name    = "cloudflared-secrets"
  project = local.project
  pool    = local.pool
}
