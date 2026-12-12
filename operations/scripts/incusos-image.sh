#!/usr/bin/env bash
set -euo pipefail

: "${INCUS_CLIENT_CERT:?required}"
: "${TAILSCALE_AUTH_KEY:?Set TAILSCALE_AUTH_KEY in secrets/production.sops.env first}"
config_dir=$1
output_dir=$2

cp "$config_dir"/{install,network,storage}.yaml .

# Enroll Tailscale on first boot using the one-time key.
yq '.tailscale.auth_key = strenv(TAILSCALE_AUTH_KEY)' \
	"$config_dir/services.yaml" >services.yaml
unset TAILSCALE_AUTH_KEY

# Trust the public client certificate provided by SecretSpec.
yq '.preseed.certificates[0].certificate = load_str(strenv(INCUS_CLIENT_CERT))' \
	"$config_dir/incus.yaml" >incus.yaml
unset INCUS_CLIENT_CERT

tar -cf seed.tar install.yaml incus.yaml network.yaml services.yaml storage.yaml
flasher-tool --format img --channel stable --seed seed.tar
chmod 600 -- ./*.img
mv -- ./*.img "$output_dir/"
