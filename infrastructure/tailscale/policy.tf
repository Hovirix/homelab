provider "tailscale" {
  scopes = ["policy_file", "networking_settings"]
}

resource "tailscale_tailnet_settings" "tailnet" {
  https_enabled = true

  lifecycle {
    prevent_destroy = true
  }
}

import {
  to = tailscale_tailnet_settings.tailnet
  id = "tailnet_settings"
}

resource "tailscale_acl" "tailnet" {
  acl = file("${path.module}/policy.hujson")

  lifecycle {
    prevent_destroy = true
  }
}
