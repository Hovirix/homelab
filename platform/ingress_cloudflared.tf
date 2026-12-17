resource "incus_instance" "cloudflared" {
  running  = true
  type     = "container"
  name     = "cloudflared"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:cloudflare/cloudflared:2026.12.1@sha256:f982e967f083fdb1c6da08954f21e839e117c269f914ec84bfb364f944788cc7"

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

