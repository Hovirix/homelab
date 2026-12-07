locals {
  # Reserve static addresses only for ACL endpoints on this bridge.
  addresses = {
    postgres                  = "10.100.0.10"
    miniflux                  = "10.100.0.11"
    traefik                   = "10.100.0.12"
    cloudflared               = "10.100.0.13"
    valkey                    = "10.100.0.14"
    authentik                 = "10.100.0.15"
    "authentik-worker"        = "10.100.0.16"
    immich                    = "10.100.0.17"
    "immich-machine-learning" = "10.100.0.18"
    vaultwarden               = "10.100.0.19"
    ntfy                      = "10.100.0.20"
    paperless                 = "10.100.0.21"
    "mail-archiver"           = "10.100.0.22"
    openclaw                  = "10.100.0.23"
    "backup-native"           = "10.100.0.24"
    victoriametrics           = "10.100.0.25"
    loki                      = "10.100.0.26"
    alloy                     = "10.100.0.27"
    grafana                   = "10.100.0.28"
    "postgres-exporter"       = "10.100.0.29"
    "valkey-exporter"         = "10.100.0.30"
  }

  # Exclude RFC 1918 ranges from application internet access.
  internet = "1.0.0.0-9.255.255.255,11.0.0.0-172.15.255.255,172.32.0.0-192.167.255.255,192.169.0.0-223.255.255.255"

  # Service modules create the named ACLs in the bridge's network project.
  nics = {
    for name, address in local.addresses : name => {
      type = "nic"
      properties = {
        network                                = "homelab"
        name                                   = "eth0"
        "ipv4.address"                         = address
        "security.ipv4_filtering"              = "true"
        "security.ipv6_filtering"              = "true"
        "security.acls"                        = "homelab-${name}"
        "security.acls.default.ingress.action" = "drop"
        "security.acls.default.egress.action"  = "drop"
      }
    }
  }

  network = {
    addresses = local.addresses
    internet  = local.internet
    nics      = local.nics
  }
}
