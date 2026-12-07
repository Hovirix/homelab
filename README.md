<div align="center">

  <picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/assets/hx-lab-logo-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset=".github/assets/hx-lab-logo-light.svg">
    <img src=".github/assets/hx-lab-logo-light.svg" alt="HX Lab logo" width="240">
  </picture>

  # Homelab

  **The Self-Hosted DevSecOps Platform**

  [![CI](https://img.shields.io/github/actions/workflow/status/Hovirix/homelab/checks.yml?style=for-the-badge&logo=githubactions&logoColor=white&label=CI&labelColor=151C28&color=005577)](https://github.com/Hovirix/homelab/actions/workflows/checks.yml)
  [![Security](https://img.shields.io/github/actions/workflow/status/Hovirix/homelab/security.yml?style=for-the-badge&logo=githubactions&logoColor=white&label=Security&labelColor=151C28&color=005577)](https://github.com/Hovirix/homelab/actions/workflows/security.yml)
  [![Release](https://img.shields.io/github/v/release/Hovirix/homelab?style=for-the-badge&logo=github&logoColor=white&labelColor=151C28&color=005577)](https://github.com/Hovirix/homelab/releases/latest)

</div>

---

## Architecture

![Homelab architecture](.github/assets/diagram.png)

## Infrastructure

The homelab runs on a Minisforum A2 powered by [IncusOS](https://linuxcontainers.org/incus-os/).

[OpenTofu](https://opentofu.org/) provisions infrastructure, while [Ansible](https://docs.ansible.com/) configures the backup container. Network infrastructure is managed separately in [Netlab](https://github.com/Hovirix/netlab).

[Cloudflare](https://www.cloudflare.com/) provides public edge services, [ntfy](https://ntfy.sh/) delivers alerts, and [Hetzner Storage Box](https://www.hetzner.com/storage/storage-box/) stores off-site backups.

## Platform

Three [Fedora CoreOS](https://fedoraproject.org/coreos/) virtual machines form a [Docker Swarm](https://docs.docker.com/engine/swarm/) cluster. The platform hosts self-hosted applications, shared data services, identity management, and observability. Services are defined declaratively as Swarm stacks.

All three VMs run on one physical host. The cluster does not provide host-level high availability.

## Storage

[OpenZFS](https://openzfs.org/) provides persistent storage, shared with Swarm nodes through [VirtioFS](https://virtio-fs.gitlab.io/). Persistent application data lives outside the VMs and survives their recreation, provided the host datasets remain intact.

Incus manages local volume snapshots. [borgmatic](https://torsion.org/borgmatic/) backs up Immich, OpenClaw, Paperless, PostgreSQL, and Vaultwarden data to Hetzner Storage Box using [Borg](https://www.borgbackup.org/) over SSH. These off-site backups do not cover every persistent directory.

## Security

Security takes priority over convenience. The approach favors minimal exposure and simple, explicit controls.

[Traefik](https://traefik.io/traefik/) routes application traffic, with public access through Cloudflare. [WireGuard](https://www.wireguard.com/) provides remote access to internal services and management interfaces. [Authentik](https://goauthentik.io/) provides application single sign-on; applications and infrastructure retain their own permission controls.

Secrets are declared through [SecretSpec](https://secretspec.dev/), stored encrypted with [SOPS](https://getsops.io/), and delivered to services as [Docker secrets](https://docs.docker.com/engine/swarm/secrets/).

The development workflow follows a [SecOps](https://www.microsoft.com/en-us/security/business/security-101/what-is-security-operations-secops) approach. CI checks workflows, infrastructure code, secrets, and container images for security issues.

## Development

Git stores the desired state. Operators apply infrastructure changes and bootstrap Swarm through Task workflows. Once bootstrapped, [Doco-CD](https://doco.cd/) polls `main` and reconciles Swarm stacks. Rebuilding still requires bootstrap access, secrets, infrastructure state, and intact data or usable backups.

## Operations

Operational workflows use [Task](https://taskfile.dev/) to orchestrate Bash and Python workers from the command line.

Run `task` to see available operations.

For Incus management over Tailscale, set `TAILSCALE_OAUTH_CLIENT_ID` and
`TAILSCALE_OAUTH_CLIENT_SECRET` in `secrets/production.sops.env` using a Tailscale
OAuth client with the `policy_file` scope. Back up the current tailnet policy and
merge any rules you still need into `infrastructure/tailscale/policy.hujson`.
Narrow broad grants that would also match `tag:incusos`. Run
`task infra:tailscale:import`, review `task infra:tailscale:plan`, then run
`task infra:tailscale:apply`. This policy applies to the whole tailnet.

After applying the policy, create a non-reusable, non-ephemeral auth key for
`tag:incusos`, set `TAILSCALE_AUTH_KEY`, and run `task infra:tailscale:enroll` via
the existing Incus LAN remote. Verify TCP 8443 from an admin device over
Tailscale with the existing `incus.home.hovirix.dev` hostname and credentials.

## Documentation

Documentation is intentionally minimal. Configuration and executable workflows are the primary reference, with project rules in [AGENTS.md](AGENTS.md) and known platform constraints in [LIMITATIONS.md](LIMITATIONS.md).

Open an [issue](https://github.com/Hovirix/homelab/issues) for questions or discussion.

## License

Licensed under the [MIT License](LICENSE).
