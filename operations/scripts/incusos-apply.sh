#!/usr/bin/env bash
set -euo pipefail

: "${INCUS_CLIENT_CERT:?required}"

desired=$(yq -o=json '.' infrastructure/incusos/services.yaml | jq -ce '
	if type != "object" or (keys - ["version", "tailscale"] | length != 0) or .version != "1" then
		error("Unsupported IncusOS service configuration")
	elif (.tailscale | type != "object" or (.enabled | type != "boolean") or .auth_key != "") then
		error("Set Tailscale enabled and leave auth_key empty in infrastructure/incusos/services.yaml")
	else .tailscale | del(.auth_key)
	end
')

incus_seed=$(yq -o=json '.' infrastructure/incusos/incus.yaml)
if ! jq -e '
	(keys == ["apply_defaults", "preseed"]) and .apply_defaults == true and
	(.preseed | keys == ["certificates"]) and
	.preseed.certificates == [{"name": "administrator", "type": "client", "certificate": ""}]
' <<<"$incus_seed" >/dev/null; then
	printf 'Unsupported Incus seed configuration; apply changes explicitly\n' >&2
	exit 1
fi

# Storage pools cannot safely be replaced or removed by a configuration edit.
storage=$(incus admin os system storage show hxlab: --format json)
desired_storage=$(yq -o=json '.' infrastructure/incusos/storage.yaml)
if ! jq -e --argjson desired "$desired_storage" '
	($desired | keys == ["pools"]) and
	(.config as $current |
	all($desired.pools[]; . as $pool |
		any($current.pools[]; . as $live | .name == $pool.name and
			all($pool | to_entries[]; . as $entry | $entry.value == $live[$entry.key]))))
' <<<"$storage" >/dev/null; then
	printf 'IncusOS storage differs from the seed; migrate or create pools explicitly\n' >&2
	exit 1
fi

fingerprint=$(openssl x509 -in "$INCUS_CLIENT_CERT" -outform DER | sha256sum | cut -d ' ' -f 1)
certificates=$(incus config trust list hxlab: --format json)
if ! jq -e --arg fingerprint "$fingerprint" '
	any(.[]; .fingerprint == $fingerprint and .name == "administrator" and
		.type == "client" and .restricted == false)
' <<<"$certificates" >/dev/null; then
	if jq -e --arg fingerprint "$fingerprint" '
		any(.[]; .name == "administrator" or .fingerprint == $fingerprint)
	' <<<"$certificates" >/dev/null; then
		printf 'Incus administrator certificate differs; update trust explicitly\n' >&2
		exit 1
	fi
	incus config trust add-certificate hxlab: "$INCUS_CLIENT_CERT" --name administrator
fi

current_network=$(incus admin os system network show hxlab: --format json | jq -ce '.config | objects')
desired_network=$(yq -o=json '.' infrastructure/incusos/network.yaml)
network_update=$(jq -c --argjson desired "$desired_network" '
	. as $current | . * $desired | select(. != $current) |
	{config: (. + {confirmation_timeout: "5m"})}
' <<<"$current_network")
if [[ -n "$network_update" ]]; then
	incus admin os system network edit hxlab: <<<"$network_update"
	incus admin os system network show hxlab: --format json >/dev/null
	incus admin os system network confirm hxlab:
	printf 'Applied IncusOS network configuration\n'
fi

service=$(incus admin os service show hxlab:tailscale --format json)
current=$(jq -ceS '.config | select(type == "object" and (.enabled | type == "boolean"))' <<<"$service")
updated=$(jq -cS --argjson desired "$desired" '. + $desired' <<<"$current")

# IncusOS rejoins when enabled or when its login server changes. A node
# waiting for machine approval has already used its key.
if jq -e --argjson desired "$desired" '
	$desired.enabled and (
		(.config.enabled | not)
		or .state.backend_state == "NeedsLogin"
		or (($desired | has("login_server")) and $desired.login_server != .config.login_server)
	)
' <<<"$service" >/dev/null; then
	auth_key=$(secretspec get -P production --reason "Enroll IncusOS in Tailscale" TAILSCALE_AUTH_KEY)
	: "${auth_key:?Set TAILSCALE_AUTH_KEY in secrets/production.sops.env first}"
	updated=$(TAILSCALE_AUTH_KEY="$auth_key" jq -c '.auth_key = env.TAILSCALE_AUTH_KEY' <<<"$updated")
elif [[ "$updated" == "$current" ]]; then
	exit 0
fi

if ! result=$(incus admin os service edit hxlab:tailscale <<<"{\"config\":$updated}" 2>&1); then
	# IncusOS can include the key in an error from tailscale up.
	auth_key=$(jq -r '.auth_key // empty' <<<"$updated")
	printf '%s\n' "${result//"$auth_key"/[redacted]}" >&2
	exit 1
fi

printf 'Applied IncusOS Tailscale configuration\n'
