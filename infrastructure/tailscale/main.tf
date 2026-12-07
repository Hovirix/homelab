resource "tailscale_acl" "tailnet" {
  acl = jsonencode({
    tagOwners = {
      "tag:incusos" = ["autogroup:owner", "autogroup:admin"]
    }

    grants = [
      {
        src = ["autogroup:owner", "autogroup:admin"]
        dst = ["tag:incusos"]
        ip  = ["tcp:8443"]
      },
    ]
  })
}

resource "tailscale_tailnet_settings" "tailnet" {
  https_enabled = true
}
