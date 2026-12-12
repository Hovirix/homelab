package incus_project

import rego.v1

test_restricted_workload if {
	block := {"project": "homelab", "config": {"security.privileged": "false"}}
	restricted_workload("incus_instance", block)
	not restricted_workload("incus_instance", object.union(block, {"project": "default"}))
	not restricted_workload("incus_instance", object.union(block, {"config": {"security.privileged": "true"}}))
	not restricted_workload("incus_instance", object.union(block, {"config": {"raw.lxc": "example"}}))
	not restricted_workload("incus_instance", object.union(block, {"config": "${var.config}"}))
}

test_merged_local_config_checked_for_all_operands if {
	fixture := [{"contents": {"locals": [{"common": {"limits.cpu": "1"}, "app": {"limits.memory": "512MiB"}, "unsafe": {"raw.lxc": "example"}}]}}]
	safe_config("${merge(local.common, local.app)}") with input as fixture
	not safe_config("${merge(local.common, local.unsafe)}") with input as fixture
	not safe_config("${merge(local.common, local.missing)}") with input as fixture
	not safe_config("${merge(local.common, var.unknown)}") with input as fixture
}

test_project_must_block_lowlevel_and_privileged_config if {
	config := {
		"features.profiles": "true",
		"restricted": "true",
		"restricted.devices.disk": "managed",
		"restricted.devices.nic": "managed",
		"restricted.networks.access": "homelab",
		"restricted.storage-pools.access": "data",
	}
	restricted_project([{"name": "homelab", "config": config}])
	every key in {"restricted.containers.lowlevel", "restricted.virtual-machines.lowlevel", "restricted.containers.privilege", "restricted.devices.proxy"} {
		not restricted_project([{"name": "homelab", "config": object.union(config, {key: "allow"})}])
	}
}

test_block_unmanaged_devices if {
	not safe_device("incus_instance", {"type": "disk", "properties": {"pool": "data", "source": "/host/data"}})
	not safe_device("incus_instance", {"type": "proxy", "properties": {}})
	not safe_device("incus_profile", {"type": "nic", "properties": {}})
	safe_device("incus_instance", {"type": "disk", "properties": {"pool": "data", "source": "app-data"}})
}
