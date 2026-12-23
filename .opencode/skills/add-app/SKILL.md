---
name: add-app
description: Adds a service to HX Lab. Use for new deployments, including identity, network access, and persistence.
---

# Add an application

Follow the nearest `platform/` example. Verify image support, health checks, database, secrets, and exact OIDC settings in upstream docs.

## Rules

- **Deployment:** Pin the image by digest and follow existing SecretSpec and OpenTofu conventions. Set only required environment variables; omit documented defaults for the pinned version unless an explicit value enforces a security requirement.
- **Access:** Set explicit network identity and ACLs. Add HTTPS probes where applicable. Check `infrastructure/cloudflare/tunnel.tf` before proposing public ingress; keep it disabled unless explicitly requested.
- **Identity:** Require Authentik SSO and group access for user-facing apps. Disable local login; stop if SSO-only login is unsupported. Configure service authentication separately.
- **Data:** Protect persistent volumes and back them up as needed. For PostgreSQL, update `platform/files/postgres/initdb/postgres-reconcile.sh` and `platform/files/postgres/pg_hba.conf`. Rotate passwords manually. Database-only apps use the PostgreSQL backup.
- **Checks:** Run relevant checks. Use `assess-image-risk` for image blockers; missing scans are unverified.

Report changes, checks, actionable manual steps, and material verification gaps.
