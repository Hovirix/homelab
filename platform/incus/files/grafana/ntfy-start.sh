#!/bin/sh
set -eu

export NTFY_GRAFANA_TOKEN
NTFY_GRAFANA_TOKEN="$(cat /run/secrets/ntfy_grafana_token)"

export HETZNER_STORAGE_METRICS_TOKEN
HETZNER_STORAGE_METRICS_TOKEN="$(cat /run/secrets/hetzner_storage_metrics_token)"

exec /run.sh
