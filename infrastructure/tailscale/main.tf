resource "tailscale_acl" "tailnet" {
  acl = jsonencode({
    tagOwners = {
      "tag:incus"  = ["autogroup:owner", "autogroup:admin"]
      "tag:router" = ["autogroup:owner", "autogroup:admin"]
    }

    autoApprovers = {
      routes = {
        "10.100.0.12/32" = ["tag:incus"]
      }
    }

    grants = [
      {
        src = ["autogroup:owner", "autogroup:admin"]
        dst = ["tag:incus"]
        ip  = ["tcp:8443"]
      },
      {
        src = ["autogroup:owner", "autogroup:admin"]
        dst = ["10.100.0.12/32"]
        ip  = ["tcp:443"]
      },
      {
        src = ["autogroup:member"]
        dst = ["tag:router"]
        ip  = ["tcp:22", "tcp:3000"]
      },
    ]
  })
}

resource "tailscale_dns_split_nameservers" "hovirix" {
  domain      = "hovirix.dev"
  nameservers = ["1.1.1.1"]
}

resource "tailscale_tailnet_settings" "tailnet" {
  https_enabled = true
}
