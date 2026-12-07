---
name: add-app
description: Use when adding a new app or service to HX Lab, such as "add Miniflux".
---

# Add an application

1. Read the application's official documentation for its image, supported version, deployment, health check, database, and authentication settings. Verify exact environment variables, secret-file support, OIDC issuer and callback URLs; do not guess. Read the relevant existing stacks and integrations before editing.

2. Require Authentik SSO and disable regular/local login. Use the `question` tool only for decisions that cannot be inferred from the request or repository: hostname, who gets admin access, persistence/backup requirements, or incompatible upstream choices. If the app cannot support SSO-only authentication, stop and report the incompatibility rather than enable local fallback.

3. Define the instance under `platform/incus/` using existing native workload conventions: a digest-pinned image, an explicit network identity, and managed volumes for persistent data.

4. For needed secrets, use the existing production SecretSpec and OpenTofu variable conventions. Never commit plaintext. PostgreSQL password rotation remains manual.

5. For PostgreSQL, update `platform/incus/files/postgres/initdb/postgres-reconcile.sh` and `platform/incus/files/postgres/pg_hba.conf` for the database and role.

6. Create the Authentik provider and application blueprint under `platform/incus/files/authentik/`. Update `memberships.yaml` for the agreed group access and disable local login using the upstream-supported settings.

7. For public ingress, update the Cloudflare hostname, native Traefik routes, and HTTPS probes. Add persistent application volumes to the native backup configuration when required; database-only apps use the PostgreSQL backup.

8. Run relevant OpenTofu, Ansible, and configuration checks. Do not deploy or apply infrastructure unless explicitly requested. Distinguish static checks from live verification.

9. If new images introduce security blockers, load `assess-image-risk` and follow its assessment, compact table, and approval rules. Adding a service does not authorize risk acceptance or exceptions; keep the CI gate and require explicit approval for scoped exceptions. Missing scans are unverified, not clean.

## Output

Always finish with these headings, in order; use `None` where appropriate:

- **Changed:** Files and behavior added.
- **Checks:** Checks run and their results, or why they could not run.
- **Manual steps:** Only actions not already automated by the repository, including required infrastructure applies, approved secret provisioning before merge, and any unavoidable SSO/admin setup. Never request or display secret values.
- **Unverified:** Runtime behavior not confirmed, especially login, backups, and HTTPS availability.
