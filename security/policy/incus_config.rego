package incus_config

import rego.v1

files := input if is_array(input)

local_value(name) := value if {
	values := [block[name] |
		some file in files
		some block in object.get(file.contents, "locals", [])
	]
	count(values) == 1
	value := values[0]
}

devices(block) := array.concat(object.get(block, "device", []), [device |
	some dynamic in object.get(block, ["dynamic", "device"], [])
	some device in dynamic.content
])

profile(reference) := block if {
	matches := [candidate |
		some file in files
		some label, blocks in object.get(file.contents, ["resource", "incus_profile"], {})
		some candidate in blocks
		reference in {candidate.name, sprintf("${incus_profile.%s.name}", [label])}
	]
	count(matches) == 1
	block := matches[0]
}
