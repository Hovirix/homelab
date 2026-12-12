package incus_backup

import rego.v1

backup_fixture(instance, profile) := [{"path": "backup.tf", "contents": {"resource": {
	"incus_instance": {"backup": [object.union({"name": "borgmatic"}, instance)]},
	"incus_profile": {"shared": [object.union({"name": "homelab"}, profile)]},
	"incus_storage_volume": {"state": [{"name": "borgmatic-state"}]},
}}}]

test_borgmatic_shared_mounts_must_be_read_only if {
	every readonly, violations in {"true": 0, "false": 1} {
		device := {"type": "disk", "properties": {"source": "${device.value}", "readonly": readonly}}
		fixture := backup_fixture({"dynamic": {"device": [{"content": [device]}]}}, {})
		result := deny with input as fixture
		count(result) == violations
	}
}

test_borgmatic_state_can_be_writable if {
	device := {"type": "disk", "properties": {
		"source": "${incus_storage_volume.state.name}",
		"path": "/var/lib/borgmatic",
	}}
	result := deny with input as backup_fixture({"device": [device]}, {})
	count(result) == 0
}

test_borgmatic_inherited_mount_checked if {
	root := {"name": "root", "type": "disk", "properties": {"pool": "data", "path": "/"}}
	shared := {"name": "shared", "type": "disk", "properties": {"pool": "data", "source": "app-data", "path": "/mnt/shared"}}
	instance := {"profiles": ["${incus_profile.shared.name}"]}
	deny == set() with input as backup_fixture(instance, {"device": [root]})
	count(deny) == 1 with input as backup_fixture(instance, {"device": [root, shared]})
}
