variable "name" { type = string }
variable "image" { type = string }
variable "project" { type = string }
variable "profiles" { type = list(string) }

variable "config" {
  type    = map(string)
  default = {}
}

variable "devices" {
  type = map(object({
    type       = string
    properties = map(string)
  }))
  default = {}
}

variable "files" {
  type = map(object({
    content = string
    mode    = optional(string, "0644")
    uid     = optional(number, 0)
    gid     = optional(number, 0)
  }))
  default = {}
}

variable "running" {
  type    = bool
  default = false
}
