package incus_project

import data.incus_config
import rego.v1

deny contains "the homelab project must restrict disks, NICs, networks, and storage pools" if {
	projects := [project |
		some file in incus_config.files
		some _, blocks in object.get(file.contents, ["resource", "incus_project"], {})
		some project in blocks
		project.name == "homelab"
	]
	not restricted_project(projects)
}

restricted_project(projects) if {
	count(projects) == 1
	projects[0].name == "homelab"
	config := resolved_config(projects[0].config)
	config["features.profiles"] in {true, "true"}
	config.restricted in {true, "true"}
	required := {
		"restricted.devices.disk": "managed",
		"restricted.devices.nic": "managed",
	}
	every key, value in required {
		config[key] == value
	}
	managed_resource(config["restricted.networks.access"], "incus_network", "homelab")
	managed_resource(config["restricted.storage-pools.access"], "incus_storage_pool", "data")
	every key, value in {
		"restricted.containers.lowlevel": "block",
		"restricted.virtual-machines.lowlevel": "block",
		"restricted.devices.proxy": "block",
	} {
		object.get(config, key, value) == value
	}
	object.get(config, "restricted.containers.privilege", "unprivileged") in {"unprivileged", "isolated"}
}

managed_resource(reference, _kind, expected) if {
	managed_value(reference, expected)
}

managed_resource(reference, kind, expected) if {
	some file in incus_config.files
	some label, blocks in object.get(file.contents, ["resource", kind], {})
	some block in blocks
	block.name == expected
	reference == sprintf("${%s.%s.name}", [kind, label])
}

deny contains msg if {
	some file in incus_config.files
	some kind in {"incus_instance", "incus_profile"}
	some name, blocks in object.get(file.contents, ["resource", kind], {})
	some block in blocks
	not restricted_workload(kind, block)
	msg := sprintf("%s: %s.%s must use the restricted homelab project with verifiable config and managed devices", [file.path, kind, name])
}

restricted_workload(kind, block) if {
	managed_value(block.project, "homelab")
	safe_config(object.get(block, "config", {}))
	every device in object.get(block, "device", []) {
		safe_device(kind, device)
	}
	every key, devices in object.get(block, "dynamic", {}) {
		key == "device"
		every device in devices {
			every content in device.content {
				content.type == "disk"
				safe_device(kind, content)
			}
		}
	}
}

safe_config(expression) if {
	config := resolved_config(expression)
	object.get(config, "security.privileged", "false") in {false, "false"}
	every key in object.keys(config) {
		not startswith(key, "raw.")
	}
}

resolved_config(config) := map if {
	map := config_map(config)
}

# Each operand must be a known map. Opaque expressions cannot establish safe keys.
resolved_config(config) := object.union_n(maps) if {
	is_string(config)
	match := regex.find_all_string_submatch_n(`^\$\{merge\(([^()]+)\)\}$`, config, 1)[0]
	operands := split(match[1], ",")
	maps := [map |
		some operand in operands
		map := config_map(sprintf("${%s}", [trim_space(operand)]))
	]
	count(maps) == count(operands)
}

config_map(config) := config if {
	is_object(config)
}

config_map(reference) := config if {
	config := incus_config.local_value(local_name(reference))
	is_object(config)
}

local_name(reference) := name if {
	is_string(reference)
	name := regex.find_all_string_submatch_n(`^\$\{local\.([a-zA-Z_][a-zA-Z0-9_-]*)\}$`, reference, 1)[0][1]
}

managed_value(value, expected) if {
	value == expected
}

managed_value(value, expected) if {
	incus_config.local_value(local_name(value)) == expected
}

safe_device("incus_instance", device) if {
	device.type == "nic"
}

safe_device(_kind, device) if {
	device.type == "disk"
	managed_value(device.properties.pool, "data")
	source := object.get(device.properties, "source", "")
	is_string(source)
	not startswith(source, "/")
}
