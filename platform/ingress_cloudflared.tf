resource "incus_instance" "cloudflared" {
  running  = true
  type     = "container"
  name     = "cloudflared"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:cloudflare/cloudflared:2026.12.2@sha256:1984c699f48667554b8249e4f4953bf3d217ec20a9f6974a3770fb79712087e4"

  config = {
    "limits.cpu"               = "1"
    "limits.memory"            = "256MiB"
    "oci.entrypoint"           = "cloudflared tunnel --no-autoupdate --metrics 0.0.0.0:2000 run"
    "environment.TUNNEL_TOKEN" = var.cloudflared_tunnel_token
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.cloudflared
  }

}

