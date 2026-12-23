# HX Lab

This repository is production desired state. `infrastructure/` provisions infrastructure and holds IncusOS seeds. `platform/` manages native workloads in the Incus `homelab` project; `platform/vms/` provisions guests. Persistent workloads use independent ZFS volumes in `data`. Network infrastructure lives in [Netlab](https://github.com/hovirix/netlab).

## Changes and checks

- Make durable changes in Git. Get explicit authorization before applying changes, mutating live services, restoring data, or destroying resources. Production plans can require production credentials.
- Use SecretSpec and SOPS conventions in `secrets/`. Keep plaintext secrets out of files and output.
- Follow the nearest working example. Prefer upstream features, explicit repetition over needless abstraction, and minimal dependencies and documentation.
- Use existing Task entry points. In `operations/`, Task calls executable workers directly, sets `dir`, and registers cleanup with `defer`. Workers do not locate the repo, change directories, install cleanup traps, or call each other. Match existing operator wording.
- Run `task lint` for code and configuration changes and the relevant `task security:*` checks. Distinguish static checks, CI evidence, and live verification.

## Git

- Use `type(scope): lowercase description` for commits, issues, and PRs. Types: `feat`, `fix`, `refactor`, `chore`. Scopes: `infrastructure`, `platform`, `operations`, `security`, `secrets`, `tools`, `deps`.
- Issues: `Goal`, `Context`, `Done when`. PRs: `What`, `Checks`.
