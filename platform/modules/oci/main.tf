resource "incus_instance" "this" {
  name     = var.name
  project  = var.project
  image    = var.image
  type     = "container"
  profiles = var.profiles
  config   = var.config
  running  = var.running

  dynamic "device" {
    for_each = var.devices
    content {
      name       = device.key
      type       = device.value.type
      properties = device.value.properties
    }
  }

  dynamic "file" {
    for_each = var.files
    content {
      target_path        = file.key
      content            = file.value.content
      mode               = file.value.mode
      uid                = file.value.uid
      gid                = file.value.gid
      create_directories = true
    }
  }

  lifecycle {
    # Ansible starts workloads after provisioning their secret volumes.
    ignore_changes = [running]
  }
}
