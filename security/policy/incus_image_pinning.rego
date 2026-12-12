package main

import data.incus_config
import rego.v1

deny contains msg if {
	some file in incus_config.files
	some name, instances in object.get(object.get(file.contents, "resource", {}), "incus_instance", {})
	some instance in instances
	image := object.get(instance, "image", null)
	not allowed_image(image)
	msg := sprintf("%s: incus_instance.%s must use a versioned OCI tag and sha256 digest or a native images: reference", [file.path, name])
}

allowed_image(image) if {
	resolved := resolved_image(image)
	valid_image(resolved)
}

resolved_image(image) := image if {
	is_string(image)
	not startswith(image, "${")
}

# Resolve a direct local reference across the platform files.
resolved_image(image) := value if {
	is_string(image)
	regex.match(`^\$\{local\.[A-Za-z_][A-Za-z0-9_-]*\}$`, image)
	local_name := trim_suffix(trim_prefix(image, "${local."), "}")
	value := incus_config.local_value(local_name)
}

# Require a numeric version tag and a SHA-256 digest for OCI images.
valid_image(image) if {
	is_string(image)
	regex.match(`^(docker|ghcr):[a-z0-9]+(([._]|__|-+|/)[a-z0-9]+)*:[vV]?[0-9]+(\.[0-9]+)*([-_][A-Za-z0-9][A-Za-z0-9_.-]*)?@sha256:[a-f0-9]{64}$`, image)
}

# Native Incus CDN images use aliases.
valid_image(image) if {
	is_string(image)
	regex.match(`^images:[A-Za-z0-9][A-Za-z0-9._-]*(/[A-Za-z0-9][A-Za-z0-9._-]*)*$`, image)
}
