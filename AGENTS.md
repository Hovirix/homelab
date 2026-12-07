# Context

HX Lab is a desired-state homelab repository treated as production.

## Map

- `infrastructure/` manages infrastructure.
- `infrastructure/incusos/` contains IncusOS installation seeds.
- `platform/incus/` manages native Incus workloads and their files.
- `platform/ansible/` configures and starts native workloads.
- `platform/swarm/` contains the legacy Docker Swarm manifests retained through cutover.
- `operations/` contains Task workflows and worker scripts.
- `secrets/` contains encrypted production secrets.

- Infra = IncusOS, Fedora CoreOS, Cloudflare, Hetzner (backups)
- Platform = native Incus in the `homelab` project; Docker Swarm remains live until cutover
- Operations = Taskfile

The native platform uses independent ZFS volumes in the `data` pool. Swarm retains its shared VirtioFS volume until the data migration is verified.
Networking is managed separately at `https://github.com/hovirix/netlab`.

## Philosophy

- GitOps
- KISS
- DRY
- Minimal dependencies
- No unnecessary documentation

## Code constraints

- Strictly minimal code
- Repetition and clarity > abstraction
- Upstream implementations > custom glue code
- Taskfiles call executable workers directly, without a `bash` or `python` prefix.
- Set working directories with Task's `dir` and register cleanup with `defer`. Workers should not locate the repository, change directories, or install cleanup traps.
- Task should orchestrate workers; workers should not call each other.

## Operator UX

- Keep operator wording concise and consistent with existing Task descriptions, prompts, and script output.

## Rules

- Never edit the Readme

## Git

Prefix every git commands with rtk.

Use `type(scope): lowercase description` for commits, issues, and pull requests.

Allowed types: `feat`, `fix`, `refactor`, `chore`.

Allowed scopes: `infrastructure`, `platform`, `operations`, `security`, `secrets`, `tools`, `deps`.

Issues: use `Goal`, `Context`, and `Done when` headings.

Pull requests: use `What` and `Checks` headings in the body.
