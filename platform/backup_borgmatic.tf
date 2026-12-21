resource "incus_instance" "borgmatic" {
  running  = true
  type     = "container"
  name     = "borgmatic"
  project  = local.project
  profiles = [incus_profile.homelab.name]
  image    = "ghcr:borgmatic-collective/borgmatic:2.2.3@sha256:706e759901ffe740e374ebc5d5cc9fcb6629e63b56cc845ad88097c45e00ee1e"

  config = {
    "limits.cpu"                 = "1"
    "limits.memory"              = "1GiB"
    "environment.TZ"             = "UTC"
    "environment.CRON"           = "0 0 * * *"
    "environment.CRON_COMMAND"   = "/etc/borgmatic.d/run-backup 2>&1"
    "environment.BORG_BASE_DIR"  = "/var/lib/borgmatic"
    "environment.XDG_STATE_HOME" = "/var/lib/borgmatic/state"
  }

  device {
    name       = "eth0"
    type       = "nic"
    properties = local.nics.borgmatic
  }

  device {
    name = "config"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.borgmatic_config.name
      path     = "/etc/borgmatic.d"
      readonly = "true"
    }
  }

  device {
    name = "secrets"
    type = "disk"
    properties = {
      pool     = local.pool
      source   = incus_storage_volume.borgmatic_secrets.name
      path     = "/run/secrets"
      readonly = "true"
    }
  }

  device {
    name = "state"
    type = "disk"
    properties = {
      pool   = local.pool
      source = incus_storage_volume.borgmatic_state.name
      path   = "/var/lib/borgmatic"
    }
  }

  dynamic "device" {
    for_each = {
      hermes          = incus_storage_volume.hermes.name
      immich          = incus_storage_volume.immich["immich"].name
      mail-archiver   = incus_storage_volume.mail_archiver.name
      omniroute       = incus_storage_volume.omniroute.name
      openclaw        = incus_storage_volume.openclaw.name
      paperless-data  = incus_storage_volume.paperless["data"].name
      paperless-media = incus_storage_volume.paperless["media"].name
      vaultwarden     = incus_storage_volume.vaultwarden.name
    }
    content {
      name = device.key
      type = "disk"
      properties = {
        pool     = local.pool
        source   = device.value
        path     = "/mnt/applications/${device.key}"
        readonly = "true"
      }
    }
  }
}

resource "incus_storage_volume" "borgmatic_config" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "borgmatic-config"
  project = local.project
  pool    = local.pool

  dynamic "file" {
    for_each = {
      "config.yaml"        = "0644"
      "ssh_config"         = "0644"
      "known_hosts"        = "0644"
      "run-backup"         = "0755"
      "report-backup"      = "0755"
      "storagebox-ssh"     = "0755"
      "storagebox-askpass" = "0755"
    }
    content {
      target_path = "/${file.key}"
      content     = file("${path.module}/files/borgmatic/${file.key}")
      mode        = file.value
    }
  }
}

resource "incus_storage_volume" "borgmatic_secrets" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "borgmatic-secrets"
  project = local.project
  pool    = local.pool

  file {
    target_path = "/storagebox-password"
    content     = var.hetzner_storage_box_password
    mode        = "0600"
  }

  file {
    target_path = "/borg_passphrase"
    content     = var.borg_passphrase
    mode        = "0600"
  }

  file {
    target_path = "/postgres_password"
    content     = var.postgres_superuser_password
    mode        = "0600"
  }
}

resource "incus_storage_volume" "borgmatic_state" {
  lifecycle {
    prevent_destroy = true
  }

  name    = "borgmatic-state"
  project = local.project
  pool    = local.pool
}
