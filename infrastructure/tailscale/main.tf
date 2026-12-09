resource "tailscale_acl" "tailnet" {
  acl = jsonencode({
    tagOwners = {
      "tag:incusos" = ["autogroup:owner", "autogroup:admin"]
    }

    autoApprovers = {
      routes = {
        "10.100.0.12/32" = ["tag:incusos"]
      }
    }

    grants = [
      {
        src = ["autogroup:owner", "autogroup:admin"]
        dst = ["tag:incusos"]
        ip  = ["tcp:8443"]
      },
      {
        src = ["autogroup:owner", "autogroup:admin"]
        dst = ["10.100.0.12/32"]
        ip  = ["tcp:443"]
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
