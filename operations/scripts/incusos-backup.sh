#!/usr/bin/env bash
set -euo pipefail
umask 077

: "${INCUS_REMOTE:?required}"

staging=${1:?Staging directory required}
backup=secrets/incusos-backup.tar.gz.sops
keys=secrets/incusos-security.sops.yaml

encrypt_export() {
	test -s "$staging/export"
	sops --encrypt --config .sops.yaml --filename-override "$1" \
		--input-type "$2" --output-type "$3" "$staging/export" >"$staging/encrypted"
	mv -- "$staging/encrypted" "$1"
}

incus admin os system backup "$staging/export"
encrypt_export "$backup" binary json
printf 'Saved %s\n' "$backup"

incus admin os system security show --format=yaml >"$staging/export"
encrypt_export "$keys" yaml yaml
incus admin os system security retrieved
printf 'Saved %s\n' "$keys"
