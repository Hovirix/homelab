package incus_network

import data.incus_config
import rego.v1

deny contains msg if {
	some file in incus_config.files
	some name, instances in object.get(file.contents, ["resource", "incus_instance"], {})
	some instance in instances
	not standard_nic(instance)
	msg := sprintf("%s: incus_instance.%s requires one filtered NIC using its own local.nics entry and only declared profiles", [file.path, name])
}

standard_nic(instance) if {
	is_array(instance.profiles)
	count(instance.profiles) > 0
	every reference in instance.profiles {
		incus_config.profile(reference)
	}
	nics := [device | some device in incus_config.devices(instance); device.type == "nic"]
	count(nics) == 1
	nics[0].name == "eth0"
	nics[0].properties in {
		sprintf("${local.nics.%s}", [instance.name]),
		sprintf("${local.nics[%q]}", [instance.name]),
	}
}

deny contains "workload NICs must use IP filtering and default-deny ACLs with scoped allow rules" if {
	not standard_nics
}

standard_nics if {
	# Conftest keeps comprehensions as expressions. Extract only the iterator and
	# flat object, and check required fields independently of order.
	expression := without_comments(incus_config.local_value("nics"))
	parts := regex.find_all_string_submatch_n(`^\$\{\{\s*for\s+(\w+)\s*,\s*(\w+)\s+in\s+local\.addresses\s*:\s*(\w+)\s*=>\s*\{([^{}]*)\}\s*\}\}$`, expression, 1)[0]
	parts[1] == parts[3]
	some file in incus_config.files
	some label, blocks in object.get(file.contents, ["resource", "incus_network_acl"], {})
	some acl in blocks
	acl.for_each == "${local.services}"
	required_attributes(parts[4], {
		"network": `"homelab"`,
		"ipv4.address": parts[2],
		"security.ipv4_filtering": `"true"`,
		"security.ipv6_filtering": `"true"`,
		"security.acls": sprintf("incus_network_acl.%s[%s].name", [label, parts[1]]),
		"security.acls.default.ingress.action": `"drop"`,
		"security.acls.default.egress.action": `"drop"`,
	})
	bounded_rules(acl.ingress, "to", "source", "from")
	bounded_rules(acl.egress, "from", "destination", "to")
	regex.match(`^\$\{merge\(\s*local\.addresses\s*,\s*local\.acl_external_peers\s*\)\}$`, incus_config.local_value("acl_peers"))
	external_peers := incus_config.local_value("acl_external_peers")
	is_object(external_peers)
	services := incus_config.local_value("services")
	is_object(services)
	every peer, address in external_peers {
		not peer in object.keys(services)
		external_peer(peer, address)
	}
	every rule in incus_config.local_value("acl_connections") {
		rule.from in (object.keys(services) | object.keys(external_peers))
		rule.to in (object.keys(services) | object.keys(external_peers))
		rule.from != "internet"
		connection_protocol(rule)
	}
	is_array(incus_config.local_value("acl_connections"))
}

required_attributes(body, required) if {
	attributes := regex.find_all_string_submatch_n(`(?m)(?:^|,)[ \t]*("[-\w.]+"|[\w-]+)[ \t]*=[ \t]*((?:\([^()\n]*\)|"[^"\n]*"|[^,"\n()])+)[ \t]*`, without_comments(body), -1)
	every key, value in required {
		[compact(attribute[2]) |
			some attribute in attributes
			trim(attribute[1], `"`) == key
		] == [compact(value)]
	}
}

compact(expression) := concat("", regex.find_n(`"[^"\n]*"|[^\s"]+`, expression, -1))

without_comments(expression) := regex.replace(expression, `("(?:\\.|[^"\\])*")|//[^\n]*|#[^\n]*|(?s:/\*.*?\*/)`, "$1 ")

bounded_rules(expression, owner, selector, peer) if {
	# The optional null branch represents an empty ACL rule set.
	parts := regex.find_all_string_submatch_n(`(?s)^\$\{\s*(?:length\([^{}]*?\)\s*==\s*0\s*\?\s*null\s*:\s*)?\[\s*for\s+(\w+)\s+in\s+local\.acl_connections\s*:\s*\{([^{}]*)\}\s*if\s+([^{}\]]+)\]\s*\}$`, without_comments(expression), 1)[0]
	iterator := parts[1]
	predicate := sprintf("%s.%s==each.key", [iterator, owner])
	compact(parts[3]) == acl_predicate(owner, iterator, predicate)
	required_attributes(parts[2], {
		"action": `"allow"`,
		selector: sprintf("local.acl_peers[%s.%s]", [iterator, peer]),
		"protocol": sprintf(`try(%s.protocol,"tcp")`, [iterator]),
		"destination_port": sprintf("try(%s.port,null)", [iterator]),
	})
}

acl_predicate("from", _iterator, predicate) := predicate

acl_predicate("to", iterator, predicate) := sprintf("%s&&try(%s.ingress,true)", [predicate, iterator])

external_peer("internet", "${local.internet}")

external_peer("host", expression) if {
	compact(expression) == "${cidrhost(local.subnet,1)}"
}

external_peer(name, address) if {
	name != "internet"
	not contains(address, "/")
	net.cidr_contains("0.0.0.0/0", address)
}

external_peer(name, address) if {
	name != "internet"
	not contains(address, "/")
	net.cidr_contains("::/0", address)
}

connection_protocol(rule) if {
	object.get(rule, "protocol", "tcp") in {"tcp", "udp"}
	regex.match(`^[0-9]+(-[0-9]+)?(,[0-9]+(-[0-9]+)?)*$`, rule.port)
}

connection_protocol(rule) if {
	rule.protocol in {"icmp4", "icmp6"}
	object.get(rule, "port", null) == null
}
