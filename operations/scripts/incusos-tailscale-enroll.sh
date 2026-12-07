#!/usr/bin/env bash
set -euo pipefail

state=$(incus admin os service show incus:tailscale --format json | jq -er '.state.backend_state')
case "$state" in
    Running | NeedsMachineAuth)
        printf 'IncusOS Tailscale state: %s\n' "$state"
        exit 0
        ;;
esac

: "${TAILSCALE_AUTH_KEY:?Set TAILSCALE_AUTH_KEY in SOPS first}"

jq -n '{config: {enabled: true, auth_key: env.TAILSCALE_AUTH_KEY}}' |
    incus admin os service edit incus:tailscale
