#!/usr/bin/env bash
set -euo pipefail

export PGHOST=/var/run/postgresql
exec bash /etc/postgresql/postgres-reconcile.sh
