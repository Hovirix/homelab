# Reuse the CLI's client identity and verified server certificate.
provider "incus" {
  default_remote = "hxlab"

  remote {
    name = "hxlab"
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
