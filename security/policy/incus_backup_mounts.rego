package incus_backup

import data.incus_config
import rego.v1

deny contains msg if {
	some file in incus_config.files
	some label, blocks in object.get(file.contents, ["resource", "incus_instance"], {})
	some instance in blocks
	borgmatic(instance)
	some device in backup_devices(instance)
	device.type == "disk"
	not borgmatic_writable_disk(device)
	not object.get(device, ["properties", "readonly"], false) in {true, "true"}
	msg := sprintf("%s: incus_instance.%s disk %s must be read-only for Borgmatic", [file.path, label, object.get(device, "name", "<unnamed>")])
}

borgmatic(instance) if {
	instance.name == "borgmatic"
}

borgmatic(instance) if {
	image := data.main.resolved_image(instance.image)
	regex.match(`^(docker|ghcr):borgmatic-collective/borgmatic[:@]`, image)
}

backup_devices(instance) := array.concat(incus_config.devices(instance), inherited) if {
	inherited := [device |
		some reference in object.get(instance, "profiles", [])
		profile := incus_config.profile(reference)
		some device in incus_config.devices(profile)
	]
}

# Incus supplies the root volume; a disk with a custom source is not the root.
borgmatic_writable_disk(device) if {
	device.properties.path == "/"
	object.get(device.properties, "source", "") == ""
}

# Borgmatic needs write access to its own state only.
borgmatic_writable_disk(device) if {
	device.properties.path == "/var/lib/borgmatic"
	some file in incus_config.files
	some label, blocks in object.get(file.contents, ["resource", "incus_storage_volume"], {})
	some volume in blocks
	volume.name == "borgmatic-state"
	device.properties.source in {volume.name, sprintf("${incus_storage_volume.%s.name}", [label])}
}
