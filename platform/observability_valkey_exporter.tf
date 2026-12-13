resource "incus_instance" "valkey_exporter" {
  running  = true
  type     = "container"
  name     = "valkey-exporter"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:oliver006/redis_exporter:v1.100.0@sha256:726d1dfe7f19aba7118541081a4991e367f6e6fda012756ab3cea3a3a9852ea9"

  config = {
    "limits.cpu"             = "1"
    "limits.memory"          = "128MiB"
    "environment.REDIS_ADDR" = "redis://valkey.homelab.internal:6379"
  }
  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics["valkey-exporter"]
  }

}
