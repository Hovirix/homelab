package incus_storage

import rego.v1

test_storage_requires_lifecycle_protection if {
	every kind in protected_types {
		fixture := [{"path": "storage.tf", "contents": {"resource": {kind: {"data": [{}]}}}}]
		result := deny with input as fixture
		count(result) == 1
	}
}

test_removed_volume_preserves_data if {
	every violations, destroy in [false, true] {
		fixture := [{"path": "storage.tf", "contents": {"removed": [{
			"from": "${incus_storage_volume.data}",
			"lifecycle": [{"destroy": destroy}],
		}]}}]
		result := deny with input as fixture
		count(result) == violations
	}
}
