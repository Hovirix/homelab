package main

deny contains msg if {
  some name
  service := input.services[name]
  service.privileged == true
  msg := sprintf("service %q must not be privileged", [name])
}

deny contains msg if {
  some name
  service := input.services[name]
  capability := service.cap_add[_]
  not allowed_capability(name, capability)
  msg := sprintf("service %q must not add capability %q", [name, capability])
}

deny contains msg if {
  some name
  service := input.services[name]
  service.user in {"0", "0:0", "root"}
  not allowed_root_user(name)
  msg := sprintf("service %q must not explicitly set a root user", [name])
}

deny contains msg if {
  some name
  service := input.services[name]
  service.network_mode == "host"
  msg := sprintf("service %q must not use host networking", [name])
}

deny contains msg if {
  some name
  service := input.services[name]
  not contains(service.image, "@sha256:")
  msg := sprintf("service %q image must be pinned by digest", [name])
}

deny contains msg if {
  some name
  service := input.services[name]
  mount := service.volumes[_]
  docker_socket_mount(mount)
  not allowed_socket_mount(name, mount)
  msg := sprintf("service %q must not mount the Docker socket", [name])
}

deny contains msg if {
  some name
  service := input.services[name]
  mount := service.volumes[_]
  docker_socket_mount(mount)
  not socket_read_only(mount)
  msg := sprintf("service %q Docker socket mount must be read-only", [name])
}

deny contains msg if {
  some name
  service := input.services[name]
  port := service.ports[_]
  not allowed_port(name, service, port)
  msg := sprintf("service %q must not publish host ports", [name])
}

deny contains msg if {
  secret_name := object.keys(input.secrets)[_]
  not input.secrets[secret_name].external
  msg := sprintf("secret %q must use the external Swarm secret model", [secret_name])
}

deny contains msg if {
  secret_name := object.keys(input.secrets)[_]
  secret := input.secrets[secret_name]
  secret.name
  not regex.match(sprintf("^%s_[a-f0-9]{12}$", [secret_name]), secret.name)
  msg := sprintf("secret %q must use a ciphertext-derived version name", [secret_name])
}

deny contains msg if {
  some name
  service := input.services[name]
  key := object.keys(service.environment)[_]
  secret_environment_key(key)
  not endswith(key, "_URL")
  not endswith(key, "_FILE")
  value := service.environment[key]
  is_string(value)
  not proxy_secrets_permission(name, service, key, value)
  not startswith(value, "/run/secrets/")
  not startswith(value, "file:///run/secrets/")
  msg := sprintf("service %q environment variable %q must reference a Swarm secret", [name, key])
}

proxy_secrets_permission(name, service, key, value) if {
  name == "socket-proxy"
  startswith(service.image, "tecnativa/docker-socket-proxy:")
  key == "SECRETS"
  value in {"0", "1"}
}

docker_socket_mount(mount) if {
  is_string(mount)
  startswith(mount, "/var/run/docker.sock:")
}

docker_socket_mount(mount) if {
  mount.type == "bind"
  mount.source == "/var/run/docker.sock"
}

allowed_socket_mount(name, mount) if {
  name in {"socket-proxy", "alloy"}
  socket_read_only(mount)
}

# Doco-CD must reach its local Swarm manager for deployment and self-update.
allowed_socket_mount(name, mount) if {
  name == "server"
  startswith(input.services[name].image, "ghcr.io/kimdre/doco-cd:")
  socket_read_only(mount)
}

# Alloy's host exporters require SYS_ADMIN and root to read host namespaces.
allowed_capability(name, capability) if {
  name == "alloy"
  capability == "SYS_ADMIN"
}

allowed_root_user(name) if name == "alloy"

socket_read_only(mount) if {
  is_string(mount)
  endswith(mount, ":ro")
}

socket_read_only(mount) if {
  mount.read_only == true
}

allowed_port(name, service, port) if {
  startswith(service.image, "traefik:")
  name == "proxy"
  port.target in {80, 443}
  port.published == port.target
}

# OpenWrt syslog; Alloy filters messages by the router's source IP.
allowed_port(name, service, port) if {
  name == "alloy"
  startswith(service.image, "grafana/alloy:")
  port.target == 1514
  port.published == 1514
  port.protocol == "tcp"
  port.mode == "host"
}

secret_environment_key(key) if regex.match("(?i)(password|secret|token|api_key)", key)
