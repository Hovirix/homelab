terraform {
  required_providers {
    incus = {
      source = "lxc/incus"
    }
  }
}

variable "platform" {
  type = object({
    project  = string
    pool     = string
    profiles = list(string)
  })
}

variable "network" {
  type = object({
    addresses = map(string)
    internet  = string
    nics = map(object({
      type       = string
      properties = map(string)
    }))
  })
}
