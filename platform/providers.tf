provider "incus" {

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
