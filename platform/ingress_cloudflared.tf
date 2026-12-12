resource "incus_instance" "cloudflared" {
  running  = true
  type     = "container"
  name     = "cloudflared"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:cloudflare/cloudflared:2026.12.0@sha256:cfe98613e211b393c5dd7dfd7adc4d302a16d87d7601b5f193edf343cc1e0254"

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

