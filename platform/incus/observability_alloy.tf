resource "incus_instance" "alloy" {
  running  = false
  type     = "container"
  name     = "alloy"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:grafana/alloy:v1.22.0@sha256:9acc2529bc1edb7f5b2bd801dd8334ebc80c158e3a9e5526ecd7c9a273d43189"
  config = {
    "oci.entrypoint"                     = "/bin/alloy run --server.http.listen-addr=0.0.0.0:12345 --storage.path=/var/lib/alloy /etc/alloy/config.alloy"
    "environment.INCUS_METRICS_CERT_B64" = base64encode(var.incus_metrics_cert)
    "environment.INCUS_METRICS_KEY_B64"  = base64encode(var.incus_metrics_key)
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.alloy
  }

  device {
    name = "config"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.alloy_config.name
      path     = "/etc/alloy"
      readonly = "true"
    }
  }

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_storage_volume" "alloy_config" {
  name    = "alloy-config"
  project = local.project
  pool    = local.pool

  file {
    target_path = "/config.alloy"
    content     = file("${path.module}/files/alloy/config.alloy")
    mode        = "0644"
  }
}

resource "incus_storage_volume" "alloy_secrets" {
  name    = "alloy-secrets"
  project = local.project
  pool    = local.pool
}
