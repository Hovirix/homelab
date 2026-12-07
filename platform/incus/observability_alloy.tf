resource "incus_instance" "alloy" {
  running  = false
  type     = "container"
  name     = "alloy"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "docker:grafana/alloy:v1.22.0@sha256:9acc2529bc1edb7f5b2bd801dd8334ebc80c158e3a9e5526ecd7c9a273d43189"
  config   = { "oci.entrypoint" = "/bin/alloy run --server.http.listen-addr=0.0.0.0:12345 --storage.path=/var/lib/alloy /etc/alloy/config.alloy" }

  device {
    name = "eth0"
    type = "nic"
    properties = {
      network                                = "homelab"
      name                                   = "eth0"
      "ipv4.address"                         = local.addresses["alloy"]
      "security.ipv4_filtering"              = "true"
      "security.ipv6_filtering"              = "true"
      "security.acls"                        = incus_network_acl.alloy.name
      "security.acls.default.ingress.action" = "drop"
      "security.acls.default.egress.action"  = "drop"
    }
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

  lifecycle {
    # Ansible starts workloads after provisioning secret volumes.
    ignore_changes = [running]
  }
}

resource "incus_network_acl" "alloy" {
  project = "default"
  name    = "homelab-alloy"

  egress = [
    for rule in [
      { peer = "10.20.0.11", port = "8443", protocol = "tcp" },
      { peer = local.addresses.victoriametrics, port = "8428", protocol = "tcp" },
      { peer = local.addresses.loki, port = "3100", protocol = "tcp" },
      { peer = local.addresses.miniflux, port = "8080", protocol = "tcp" },
      { peer = local.addresses.traefik, port = "8082", protocol = "tcp" },
      { peer = local.addresses.grafana, port = "3000", protocol = "tcp" },
      { peer = local.addresses["postgres-exporter"], port = "9187", protocol = "tcp" },
      { peer = local.addresses["valkey-exporter"], port = "9121", protocol = "tcp" },
      ] : {
      action           = "allow"
      state            = "enabled"
      destination      = rule.peer
      protocol         = rule.protocol
      destination_port = rule.port
    }
  ]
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
