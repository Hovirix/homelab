package incus_network

import rego.v1

nic := {"type": "nic", "name": "eth0", "properties": "${local.nics.app}"}

test_standard_nic_only if {
	fixture := [{"contents": {"resource": {"incus_profile": {"shared": [{"name": "homelab"}]}}}}]
	valid := {"name": "app", "profiles": ["${incus_profile.shared.name}"], "device": [nic]}
	standard_nic(valid) with input as fixture
	not standard_nic(object.union(valid, {"device": [nic, nic]})) with input as fixture
	not standard_nic(object.union(valid, {"name": "another-app"})) with input as fixture
	not standard_nic(object.union(valid, {"profiles": ["default"]})) with input as fixture
}

ingress := `${[for connection in local.acl_connections : {
    protocol = try(connection.protocol, "tcp")
    destination_port = try(connection.port, null)
    source = local.acl_peers[connection.from]
    action = "allow"
  } if connection.to == each.key && try(connection.ingress, true)]}`

test_acl_requires_source_and_port_scope if {
	bounded_rules(ingress, "to", "source", "from")
	not bounded_rules(replace(ingress, "source = local.acl_peers[connection.from]", ""), "to", "source", "from")
	not bounded_rules(replace(ingress, "try(connection.port, null)", "null"), "to", "source", "from")
}

test_required_attributes_are_order_independent if {
	required := {"network": `"homelab"`, "security.acls.default.ingress.action": `"drop"`}
	required_attributes(`network = "homelab", "security.acls.default.ingress.action" = "drop"`, required)
	required_attributes(
		`"security.acls.default.ingress.action" = "drop" # Keep this closed.
network = "homelab"`,
		required,
	)
	not required_attributes(`network = "homelab", "security.acls.default.ingress.action" = "allow"`, required)
}
