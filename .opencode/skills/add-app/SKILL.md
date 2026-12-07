---
name: add-app
description: Use when adding a new app or service to HX Lab, such as "add Miniflux".
---

# Add an application

1. Read the application's official documentation for its image, supported version, deployment, health check, database, and authentication settings. Verify exact environment variables, secret-file support, OIDC issuer and callback URLs; do not guess. Read the relevant existing stacks and integrations before editing.

2. Require Authentik SSO and disable regular/local login. Use the `question` tool only for decisions that cannot be inferred from the request or repository: hostname, who gets admin access, persistence/backup requirements, or incompatible upstream choices. If the app cannot support SSO-only authentication, stop and report the incompatibility rather than enable local fallback.

3. Add the smallest working stack under `platform/swarm/<app>/stack.yml` and register it in `.doco-cd.yml`. Follow existing Swarm conventions: versioned digest-pinned image, external networks and secrets, Traefik labels, health check, rollback, and no published host ports. Add dependencies only when required by the app.

4. For each needed secret, update `secretspec.toml` under `[profiles.production]` and `[scopes.swarm]`, using the existing generation/composition conventions, and reference its `/run/secrets/` file in the stack using upstream `_FILE` options where available. For PostgreSQL URLs, use a composed secret and URL-safe password (or an upstream-supported non-URL connection format). Doco-cd consumes existing external Swarm secrets; it does not provision them. With explicit approval, run `task secrets:deploy` to provision secrets and render version names before merging the stack references. Never invent ciphertext-derived secret names or commit plaintext. PostgreSQL password rotation remains manual.

5. If using PostgreSQL, update `platform/incus/files/postgres/initdb/postgres-reconcile.sh`, its reconcile service secrets in `platform/swarm/postgres/stack.yml`, and the matching database/role rule in `platform/incus/files/postgres/pg_hba.conf`. Bump affected Swarm config names in the stack when changing immutable configs.

6. Create an Authentik provider/application blueprint under `platform/incus/files/authentik/`, mount it and its client secrets in `platform/swarm/authentik/stack.yml`, and update `memberships.yaml` for the agreed group access. Match upstream callback, scopes, account creation, and admin mapping so the intended users can sign in with SSO from the first deployment. Bump the changed blueprint's Swarm config name. Disable regular/local login using the documented upstream setting; do not add local-login bootstrap credentials.

7. For public ingress, add the hostname to `infrastructure/cloudflare/locals.tf`. If the app needs filesystem state, configure its directory in the shared Incus `swarm` volume through `infrastructure/incus/fcos/common/etc/tmpfiles.d/swarm.conf` and an appropriate bind mount; include it in `platform/ansible/files/backup/borgmatic.yaml` if it needs off-site backup. Database-only apps already use the shared PostgreSQL backup; do not add an empty directory. For an exposed app, add an HTTPS probe in `platform/swarm/observability/alloy/blackbox.alloy` and its missing-probe expression in `platform/incus/files/grafana/provisioning/alerting/blackbox.yml`.

8. Run only relevant checks: `docker stack config -c <new stack>` and changed stacks, `conftest test --quiet --policy security/policy <new stack>` and changed stacks, plus applicable formatting/lint checks. Do not deploy or apply infrastructure unless explicitly requested. Distinguish static checks from live verification.

9. If new images introduce security blockers, load `assess-image-risk` and follow its assessment, compact table, and approval rules. Adding a service does not authorize risk acceptance or exceptions; keep the CI gate and require explicit approval for scoped exceptions. Missing scans are unverified, not clean.

## Output

Always finish with these headings, in order; use `None` where appropriate:

- **Changed:** Files and behavior added.
- **Checks:** Checks run and their results, or why they could not run.
- **Manual steps:** Only actions not already automated by the repository, including required infrastructure applies, approved secret provisioning before merge, and any unavoidable SSO/admin setup. Never request or display secret values.
- **Unverified:** Runtime behavior not confirmed, especially login, backups, and HTTPS availability.
