package main

sha := "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"

app_image := sprintf("example/app:1.0@sha256:%s", [sha])
traefik_image := sprintf("traefik:v3@sha256:%s", [sha])
socket_image := sprintf("example/socket-proxy:1@sha256:%s", [sha])

test_allows_compliant_stack if {
  violations := deny with input as compliant_stack
  count(violations) == 0
}

test_denies_privileged_containers if {
  deny with input as object.union(compliant_stack, {"services": {"app": {"image": app_image, "privileged": true}}})
}

test_denies_unapproved_capabilities if {
  deny with input as {
    "services": {
      "app": {
        "cap_add": ["SYS_ADMIN"],
        "image": app_image,
      },
    },
  }
}

test_denies_unapproved_explicit_root_user if {
  deny with input as {
    "services": {
      "app": {
        "image": app_image,
        "user": "0:0",
      },
    },
  }
}

test_denies_unpinned_images if {
  deny with input as {"services": {"app": {"image": "example/app:1.0"}}}
}

test_denies_non_ingress_ports if {
  deny with input as {"services": {"app": {"image": app_image, "ports": [{"target": 8080, "published": 8080}]}}}
}

test_denies_plaintext_secret_environment if {
  deny with input as {"services": {"app": {"image": app_image, "environment": {"APP_TOKEN": "plaintext"}}}}
}

test_allows_socket_proxy_secrets_permission if {
  service := {"image": sprintf("tecnativa/docker-socket-proxy:v1@sha256:%s", [sha]), "environment": {"SECRETS": "1"}}
  violations := deny with input as {"services": {"socket-proxy": service}}
  count(violations) == 0
  deny with input as {"services": {"app": service}}
  deny with input as {"services": {"socket-proxy": object.union(service, {"environment": {"SECRETS": "plaintext"}})}}
}

test_allows_only_doco_cd_server_socket if {
  mount := "/var/run/docker.sock:/var/run/docker.sock:ro"
  service := {"image": sprintf("ghcr.io/kimdre/doco-cd:1@sha256:%s", [sha]), "volumes": [mount]}
  violations := deny with input as {"services": {"server": service}}
  count(violations) == 0
  deny with input as {"services": {"app": service}}
  deny with input as {"services": {"server": object.union(service, {"image": app_image})}}
  deny with input as {"services": {"server": object.union(service, {"volumes": ["/var/run/docker.sock:/var/run/docker.sock"]})}}
}

test_denies_unversioned_secret_name if {
  deny with input as object.union(compliant_stack, {"secrets": {"app_token": {"external": true, "name": "app_token"}}})
}

compliant_stack := {
  "services": {
    "proxy": {
      "image": traefik_image,
      "ports": [
        {"target": 80, "published": 80},
        {"target": 443, "published": 443},
      ],
    },
    "socket-proxy": {
      "image": socket_image,
      "volumes": ["/var/run/docker.sock:/var/run/docker.sock:ro"],
    },
    "app": {
      "image": app_image,
      "secrets": ["app_token"],
      "environment": {"APP_TOKEN_FILE": "/run/secrets/app_token"},
    },
  },
  "secrets": {"app_token": {"external": true, "name": "app_token_aaaaaaaaaaaa"}},
}

test_allows_only_alloy_host_syslog_port if {
  service := {"image": sprintf("grafana/alloy:v1@sha256:%s", [sha])}
  port := {"target": 1514, "published": 1514, "protocol": "tcp", "mode": "host"}
  allowed_port("alloy", service, port)
  not allowed_port("app", service, port)
  not allowed_port("alloy", {"image": app_image}, port)
  not allowed_port("alloy", service, object.union(port, {"published": 514}))
  not allowed_port("alloy", service, object.union(port, {"target": 12345}))
  not allowed_port("alloy", service, object.union(port, {"protocol": "udp"}))
  not allowed_port("alloy", service, object.union(port, {"mode": "ingress"}))
}
