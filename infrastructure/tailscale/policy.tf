provider "tailscale" {
  scopes = ["policy_file"]
}

resource "tailscale_acl" "tailnet" {
  acl = file("${path.module}/policy.hujson")

  lifecycle {
    prevent_destroy = true
  }
}
