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
    "raw.dnsmasq"  = "address=/authentik.hovirix.dev/10.100.0.12" # Might need to review this: https://linuxcontainers.org/incus/docs/main/reference/network_bridge/#network_bridge-common:raw.dnsmasq
  }
}
