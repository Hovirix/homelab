locals {
  sources = toset([
    "immich",
    "mail-archiver",
    "openclaw",
    "paperless-data",
    "paperless-media",
    "vaultwarden",
  ])

  backup_disks = {
    for source in local.sources : source => {
      type = "disk"
      properties = {
        pool     = var.platform.pool
        source   = source
        path     = "/mnt/applications/${source}"
        readonly = "true"
      }
    }
  }
}
