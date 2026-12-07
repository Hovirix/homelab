#!/usr/bin/env bash

set -euo pipefail

export PGHOST="${PGHOST:-postgres}" PGUSER="${PGUSER:-postgres}" PGDATABASE=postgres

export PGPASSWORD="${POSTGRES_PASSWORD:?}"

if ! timeout 300 bash -c 'until pg_isready >/dev/null 2>&1; do sleep 2; done'; then
  printf 'PostgreSQL did not become ready within five minutes.\n' >&2
  exit 1
fi

psql -X \
  --set=ON_ERROR_STOP=1 \
  --set=superuser_password="$PGPASSWORD" \
  --set=authentik_password="${POSTGRES_AUTHENTIK_PASSWORD:?}" \
  --set=grafana_password="${POSTGRES_GRAFANA_PASSWORD:?}" \
  --set=immich_password="${POSTGRES_IMMICH_PASSWORD:?}" \
  --set=miniflux_password="${POSTGRES_MINIFLUX_PASSWORD:?}" \
  --set=ntfy_password="${POSTGRES_NTFY_PASSWORD:?}" \
  --set=mail_archiver_password="${POSTGRES_MAIL_ARCHIVER_PASSWORD:?}" \
  --set=paperless_password="${POSTGRES_PAPERLESS_PASSWORD:?}" \
  --set=vaultwarden_password="${POSTGRES_VAULTWARDEN_PASSWORD:?}" \
  --set=exporter_password="${POSTGRES_EXPORTER_PASSWORD:?}" <<'SQL'

ALTER ROLE postgres PASSWORD :'superuser_password';

SELECT 'CREATE ROLE ntfy LOGIN'
WHERE NOT EXISTS (
  SELECT FROM pg_roles WHERE rolname = 'ntfy'
)\gexec

ALTER ROLE ntfy PASSWORD :'ntfy_password';

SELECT 'CREATE DATABASE ntfy OWNER ntfy'
WHERE NOT EXISTS (
  SELECT FROM pg_database WHERE datname = 'ntfy'
)\gexec

SELECT 'CREATE ROLE postgres_exporter LOGIN'
WHERE NOT EXISTS (
  SELECT FROM pg_roles WHERE rolname = 'postgres_exporter'
)\gexec

ALTER ROLE postgres_exporter WITH NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION PASSWORD :'exporter_password';
GRANT pg_monitor TO postgres_exporter;
GRANT CONNECT ON DATABASE postgres TO postgres_exporter;
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

SELECT 'CREATE ROLE miniflux LOGIN'
WHERE NOT EXISTS (
  SELECT FROM pg_roles WHERE rolname = 'miniflux'
)\gexec

ALTER ROLE miniflux PASSWORD :'miniflux_password';

SELECT 'CREATE DATABASE miniflux OWNER miniflux'
WHERE NOT EXISTS (
  SELECT FROM pg_database WHERE datname = 'miniflux'
)\gexec

SELECT 'CREATE ROLE mail_archiver LOGIN'
WHERE NOT EXISTS (
  SELECT FROM pg_roles WHERE rolname = 'mail_archiver'
)\gexec

ALTER ROLE mail_archiver PASSWORD :'mail_archiver_password';

SELECT 'CREATE DATABASE mail_archiver OWNER mail_archiver'
WHERE NOT EXISTS (
  SELECT FROM pg_database WHERE datname = 'mail_archiver'
)\gexec

SELECT 'CREATE ROLE authentik LOGIN'
WHERE NOT EXISTS (
  SELECT FROM pg_roles WHERE rolname = 'authentik'
)\gexec

SELECT 'CREATE ROLE paperless LOGIN'
WHERE NOT EXISTS (
  SELECT FROM pg_roles WHERE rolname = 'paperless'
)\gexec

SELECT 'CREATE ROLE grafana LOGIN'
WHERE NOT EXISTS (
  SELECT FROM pg_roles WHERE rolname = 'grafana'
)\gexec

SELECT 'CREATE ROLE vaultwarden LOGIN'
WHERE NOT EXISTS (
  SELECT FROM pg_roles WHERE rolname = 'vaultwarden'
)\gexec

SELECT 'CREATE ROLE immich LOGIN'
WHERE NOT EXISTS (
  SELECT FROM pg_roles WHERE rolname = 'immich'
)\gexec

ALTER ROLE authentik PASSWORD :'authentik_password';
ALTER ROLE grafana PASSWORD :'grafana_password';
ALTER ROLE immich PASSWORD :'immich_password';
ALTER ROLE paperless PASSWORD :'paperless_password';
ALTER ROLE vaultwarden PASSWORD :'vaultwarden_password';

SELECT 'CREATE DATABASE authentik OWNER authentik'
WHERE NOT EXISTS (
  SELECT FROM pg_database WHERE datname = 'authentik'
)\gexec

SELECT 'CREATE DATABASE paperless OWNER paperless'
WHERE NOT EXISTS (
  SELECT FROM pg_database WHERE datname = 'paperless'
)\gexec

SELECT 'CREATE DATABASE grafana OWNER grafana'
WHERE NOT EXISTS (
  SELECT FROM pg_database WHERE datname = 'grafana'
)\gexec

SELECT 'CREATE DATABASE vaultwarden OWNER vaultwarden'
WHERE NOT EXISTS (
  SELECT FROM pg_database WHERE datname = 'vaultwarden'
)\gexec

SELECT 'CREATE DATABASE immich OWNER immich'
WHERE NOT EXISTS (
  SELECT FROM pg_database WHERE datname = 'immich'
)\gexec

\connect immich
CREATE EXTENSION IF NOT EXISTS vchord CASCADE;
CREATE EXTENSION IF NOT EXISTS earthdistance CASCADE;
SQL
