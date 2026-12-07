# Reuse the CLI's client identity and verified server certificate.
provider "incus" {
  default_remote = "incus"

  remote {
    name = "incus"
  }

  remote {
    name     = "ghcr"
    address  = "https://ghcr.io"
    protocol = "oci"
  }

  remote {
    name     = "docker"
    address  = "https://docker.io"
    protocol = "oci"
  }
}
