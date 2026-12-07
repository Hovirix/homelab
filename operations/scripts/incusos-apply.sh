#!/usr/bin/env bash
set -euo pipefail

desired=$(yq -o=json '.tailscale' infrastructure/incusos/services.yaml)
if ! jq -e 'type == "object" and (.enabled | type == "boolean") and (.auth_key == "")' \
	<<<"$desired" >/dev/null; then
	printf 'Set Tailscale enabled and leave auth_key empty in infrastructure/incusos/services.yaml\n' >&2
	exit 1
fi
desired=$(jq -c 'del(.auth_key)' <<<"$desired")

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
	printf 'IncusOS Tailscale configuration is up to date\n'
	exit 0
fi

if ! result=$(printf '{"config":%s}\n' "$updated" | incus admin os service edit hxlab:tailscale 2>&1); then
	# IncusOS can include the key in an error from tailscale up.
	auth_key=$(jq -r '.auth_key // empty' <<<"$updated")
	if [[ -n "$auth_key" ]]; then
		result=${result//"$auth_key"/[redacted]}
	fi
	printf '%s\n' "$result" >&2
	exit 1
fi

printf 'Applied IncusOS Tailscale configuration\n'
