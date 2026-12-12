resource "incus_instance" "alloy" {
  running  = true
  type     = "container"
  name     = "alloy"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:grafana/alloy:v1.22.1@sha256:74a1164f67d9ca7aa08e2d83cbe757bfcc1347376f89b90ac41ab1b668881ee9"
  config = {
    "limits.cpu"     = "2"
    "limits.memory"  = "1GiB"
    "oci.entrypoint" = "/bin/alloy run --server.http.listen-addr=0.0.0.0:12345 --storage.path=/var/lib/alloy /etc/alloy/config.alloy"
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

  device {
    name = "secrets"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.alloy_secrets.name
      path     = "/run/secrets"
      readonly = "true"
    }
  }
}

resource "incus_network_forward" "router_syslog" {
  project        = "default"
  network        = local.nics.alloy.network
  listen_address = local.acl_peers.incus

  ports = [{
    description    = "Router syslog"
    protocol       = "tcp"
    listen_port    = "1514"
    target_port    = "1514"
    target_address = local.addresses.alloy
  }]
}

resource "incus_storage_volume" "alloy_config" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "alloy-config"
  project = local.project
  pool    = local.pool

  file {
    target_path = "/config.alloy"
    content     = file("${path.module}/files/alloy/config.alloy")
    mode        = "0644"
  }

  file {
    target_path = "/blackbox.yml"
    content     = file("${path.module}/files/alloy/blackbox.yml")
    mode        = "0644"
  }
}

resource "incus_storage_volume" "alloy_secrets" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "alloy-secrets"
  project = local.project
  pool    = local.pool

  file {
    target_path = "/incus_metrics_cert"
    content     = var.incus_metrics_cert
    mode        = "0400"
  }

  file {
    target_path = "/incus_metrics_key"
    content     = var.incus_metrics_key
    mode        = "0400"
  }
}

