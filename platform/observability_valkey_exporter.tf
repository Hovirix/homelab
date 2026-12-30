resource "incus_instance" "valkey_exporter" {
  running  = true
  type     = "container"
  name     = "valkey-exporter"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:oliver006/redis_exporter:v1.101.1@sha256:fc7bcb37a53b0e2d29f5714d7fb7bc34a6fc43384e47dd2a9e3d85a14777806c"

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
