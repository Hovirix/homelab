resource "incus_instance" "valkey_exporter" {
  running  = false
  type     = "container"
  name     = "valkey-exporter"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:oliver006/redis_exporter:v1.99.0@sha256:2c0cdc2452096b5af460d870e72fa6ee2ebb971780f443a616885685d2c0ebad"

  config = { "environment.REDIS_ADDR" = "redis://valkey.homelab.internal:6379" }
  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics["valkey-exporter"]
  }

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}
