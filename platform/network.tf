locals {
  nics = {
    for name, address in local.addresses : name => {
      network                                = "homelab"
      name                                   = "eth0"
      "ipv4.address"                         = address
      "security.ipv4_filtering"              = "true"
      "security.ipv6_filtering"              = "true"
      "security.acls"                        = incus_network_acl.service[name].name
      "security.acls.default.ingress.action" = "drop"
      "security.acls.default.egress.action"  = "drop"
    }
  }
}
