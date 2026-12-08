package main

import rego.v1

digest := "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
image := sprintf("ghcr:example/app:1.2.3@sha256:%s", [digest])

files(value) := [{
	"path": "platform/app.tf",
	"contents": {"resource": {"incus_instance": {"app": [{"image": value}]}}},
}]

test_pinned_image if {
	every tag in ["2", "v2.1", "2.1.0-alpine"] {
		result := deny with input as files(sprintf("ghcr:example/app:%s@sha256:%s", [tag, digest]))
		count(result) == 0
	}
}

test_invalid_images if {
	every value in [
		"ghcr:example/app:1.2.3",
		sprintf("ghcr:example/app@sha256:%s", [digest]),
		sprintf("ghcr:example/app:latest@sha256:%s", [digest]),
		sprintf("ghcr:example/app:Latest@sha256:%s", [digest]),
		sprintf("ghcr:example/app:main@sha256:%s", [digest]),
		sprintf("ghcr:example/app:stable@sha256:%s", [digest]),
		sprintf("ghcr:example/app:latest-alpine@sha256:%s", [digest]),
		"ghcr:example/app:1.2.3@sha256:abc",
		sprintf("ghcr:example/app:1.2.3@sha256:%s", [upper(digest)]),
		"${var.image}",
		null,
	] {
		result := deny with input as files(value)
		count(result) == 1
	}
}

test_local_image if {
	fixture := array.concat(files("${local.app_image}"), [{
		"path": "platform/locals.tf",
		"contents": {"locals": [{"app_image": image}]},
	}])
	result := deny with input as fixture
	count(result) == 0
}

test_invalid_local if {
	every value in ["${var.image}", sprintf("docker:example/app:latest@sha256:%s", [digest]), null] {
		fixture := array.concat(files("${local.app_image}"), [{
			"path": "platform/locals.tf",
			"contents": {"locals": [{"app_image": value}]},
		}])
		result := deny with input as fixture
		count(result) == 1
	}
}

test_missing_image if {
	fixture := [{"path": "app.tf", "contents": {"resource": {"incus_instance": {"app": [{}]}}}}]
	result := deny with input as fixture
	count(result) == 1
}

test_native_image if {
	every value in ["images:ubuntu/26.04/desktop", "images:debian/13"] {
		result := deny with input as files(value)
		count(result) == 0
	}
}

test_invalid_native_image if {
	every value in ["images:", "images:${var.image}", "other:ubuntu/26.04/desktop"] {
		result := deny with input as files(value)
		count(result) == 1
	}
}
