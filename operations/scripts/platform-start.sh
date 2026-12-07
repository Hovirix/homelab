#!/usr/bin/env bash

set -euo pipefail

running=$(incus list hxlab: --project homelab status=running --format csv -c n)
for instance in postgres valkey miniflux traefik; do
	if ! grep -Fxq "$instance" <<<"$running"; then
		incus start --project homelab "hxlab:$instance"
	fi
	if [[ $instance == postgres ]]; then
		if ! incus exec --project homelab hxlab:postgres -- bash /etc/postgresql/postgres-reconcile.sh >/dev/null 2>&1; then
			printf 'PostgreSQL reconciliation failed.\n' >&2
			exit 1
		fi
	fi
done

for attempt in {1..21}; do
	if timeout 10 incus exec --project homelab hxlab:miniflux -- /usr/bin/miniflux -healthcheck auto; then
		exit 0
	fi
	if [[ $attempt != 21 ]]; then
		sleep 3
	fi
done

printf 'Miniflux did not become ready.\n' >&2
exit 1
