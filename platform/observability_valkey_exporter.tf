resource "incus_instance" "valkey_exporter" {
  running  = true
  type     = "container"
  name     = "valkey-exporter"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:oliver006/redis_exporter:v1.101.0@sha256:84e03303fc739516f5c91f8f7fb272d8976188830dcbb89c4e37eef67333d92a"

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
