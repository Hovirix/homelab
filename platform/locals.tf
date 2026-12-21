locals {
  subnet = "10.100.0.0/24"

  services = {
    postgres                  = 10
    miniflux                  = 11
    traefik                   = 12
    cloudflared               = 13
    valkey                    = 14
    authentik                 = 15
    "authentik-worker"        = 16
    immich                    = 17
    "immich-machine-learning" = 18
    vaultwarden               = 19
    ntfy                      = 20
    paperless                 = 21
    "mail-archiver"           = 22
    openclaw                  = 23
    borgmatic                 = 24
    victoriametrics           = 25
    loki                      = 26
    alloy                     = 27
    grafana                   = 28
    "postgres-exporter"       = 29
    "valkey-exporter"         = 30
    omniroute                 = 31
    hermes                    = 32
  }

  addresses = {
    for name, host in local.services :
    name => cidrhost(local.subnet, host)
  }

  # Exclude RFC 1918 ranges.
  internet = "1.0.0.0-9.255.255.255,11.0.0.0-172.15.255.255,172.32.0.0-192.167.255.255,192.169.0.0-223.255.255.255"
}
