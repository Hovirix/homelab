#!/usr/bin/env bash
set -euo pipefail

: "${INCUS_CLIENT_CERT:?required}"
: "${TAILSCALE_AUTH_KEY:?Set TAILSCALE_AUTH_KEY in secrets/production.sops.env first}"
seed_dir=${1:?Seed directory required}

cp infrastructure/incusos/{install,network,storage}.yaml "$seed_dir/"

# Enroll Tailscale on first boot using the one-time key.
yq '.tailscale.auth_key = strenv(TAILSCALE_AUTH_KEY)' \
	infrastructure/incusos/services.yaml >"$seed_dir/services.yaml"
unset TAILSCALE_AUTH_KEY

# Trust the public client certificate provided by SecretSpec.
yq '.preseed.certificates[0].certificate = load_str(strenv(INCUS_CLIENT_CERT))' \
	infrastructure/incusos/incus.yaml >"$seed_dir/incus.yaml"

tar -C "$seed_dir" -cf "$seed_dir/seed.tar" install.yaml incus.yaml network.yaml services.yaml storage.yaml
