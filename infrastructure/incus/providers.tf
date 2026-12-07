# Reuse the CLI's client identity and verified server certificate.
provider "incus" {
  default_remote = "hxlab"

  remote {
    name = "hxlab"
  }
}
