# Incus managed bridges live in default; project-owned networks require OVN.
resource "incus_network" "homelab" {
  name    = "homelab"
  project = "default"
  type    = "bridge"

  config = {
    "ipv4.address" = "10.100.0.1/24"
    "ipv4.nat"     = "true"
    "ipv6.address" = "none"
    "dns.domain"   = "homelab.internal"
    "dns.mode"     = "managed"
    # Resolve lab hostnames directly to Traefik for guests on this bridge.
    "raw.dnsmasq" = "address=/hovirix.dev/10.100.0.12"
  }
}
