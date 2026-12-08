package incus_storage

import data.incus_config
import rego.v1

protected_types := {"incus_storage_volume", "incus_storage_pool", "incus_project"}

deny contains msg if {
	some file in incus_config.files
	some kind in protected_types
	some name, blocks in object.get(file.contents, ["resource", kind], {})
	some block in blocks
	object.get(block, ["lifecycle", 0, "prevent_destroy"], false) != true
	msg := sprintf("%s: %s.%s requires prevent_destroy = true", [file.path, kind, name])
}

# Removing a block from state must leave the Incus resource intact.
deny contains msg if {
	some file in incus_config.files
	some block in object.get(file.contents, "removed", [])
	some kind in protected_types
	regex.match(sprintf(`^\$\{(module\.[^ .}]+[.])*%s\.`, [kind]), object.get(block, "from", ""))
	object.get(block, ["lifecycle", 0, "destroy"], true) != false
	msg := sprintf("%s: %s requires destroy = false", [file.path, block.from])
}
