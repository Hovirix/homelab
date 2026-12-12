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
  [![Release](https://img.shields.io/github/v/release/Hovirix/homelab?style=for-the-badge&logo=github&logoColor=white&label=Release&labelColor=151C28&color=005577)](https://github.com/Hovirix/homelab/releases/latest)

</div>

---

## Architecture

![Homelab architecture](.github/assets/diagram.png)

This repository defines how HX Lab is built and operated. It brings host setup, application deployment, and day-to-day operations such as backups and recovery into one place, so the lab can be managed and rebuilt from version-controlled configuration.

Applications run as containers and virtual machines on a single IncusOS host. Network infrastructure is managed separately in [Netlab](https://github.com/Hovirix/netlab).

## Features

<details>
<summary><b>Infrastructure</b></summary>

- Automated IncusOS installation and configuration.
- Declarative provisioning of local and cloud resources.
- Per-workload CPU and memory limits.
- Workloads, configuration and data managed independently.
- Shared database and caching services.

</details>

<details>
<summary><b>Networking</b></summary>

- Dedicated management network.
- Internal DNS and service discovery.
- Reverse proxy and automated TLS certificates through Traefik.
- Public web access through Cloudflare Tunnel.
- Private application access and remote administration through Tailscale.

</details>

<details>
<summary><b>Security</b></summary>

- Centralized application SSO through Authentik.
- WebAuthn and TOTP multi-factor authentication.
- Group-based authorization and application role mapping.
- Certificate-based infrastructure administration.
- Incoming and outgoing workload traffic blocked unless explicitly allowed.
- Explicit service-to-service permissions and IP address filtering.
- Restricted Incus project and controlled device access.
- Application-specific database roles and access restrictions.
- DNSSEC, HTTPS enforcement and Cloudflare WAF.
- Secret management through SecretSpec and SOPS.
- Encrypted OpenTofu state and plans.

</details>

<details>
<summary><b>Storage & Recovery</b></summary>

- Mirrored ZFS storage with persistent volume deletion protection.
- Hourly snapshots with seven-day retention for selected volumes.
- Daily encrypted off-site backups through Borgmatic and Hetzner Storage Box.
- Logical PostgreSQL backups.
- Daily, weekly and monthly backup retention.
- Guided recovery from local snapshots or off-site backups.
- Coordinated workload shutdown, backup locking and pre-restore rollback copies.
- Encrypted IncusOS configuration backups and recovery key exports.

</details>

<details>
<summary><b>Observability</b></summary>

- Metrics and log collection through Grafana Alloy, VictoriaMetrics and Loki.
- Host, workload, application, database and reverse proxy monitoring.
- Storage capacity and disk health monitoring.
- Application availability, DNS and internet connectivity probes.
- Network traffic, latency and Wi-Fi monitoring.
- Centralized Incus events, router logs and backup logs.
- Grafana dashboards and alerting.
- Infrastructure, backup and authentication event notifications through ntfy.

</details>

<details>
<summary><b>Development & CI</b></summary>

- Reproducible development environment with Nix.
- Automated dependency updates with Renovate.
- Code formatting, linting and configuration validation.
- Digest-pinned OCI images and GitHub Actions.

**Security pipeline**

- Container vulnerability, infrastructure misconfiguration and secret scanning with Trivy.
- Infrastructure policy enforcement and testing with Conftest.
- GitHub Actions security auditing with Zizmor.
- Pull request checks for new vulnerabilities and scheduled full inventory scans.
- CI gates for newly introduced high- and critical-severity vulnerabilities with available fixes.
- Time-limited vulnerability exceptions and tracking of inherited findings.
- Pull request reports, GitHub code scanning integration and historical vulnerability inventories.

</details>

## Repository Structure

| Directory | Description |
|---|---|
| `infrastructure/` | Host configuration and infrastructure provisioning. |
| `platform/` | Workload definitions and service configuration. |
| `operations/` | Taskfiles and operational scripts. |
| `security/` | Security policies, tests and scanner configuration. |
| `secrets/` | Encrypted production secrets. |

## Operations

[Task](https://taskfile.dev/) provides a cli for all the homelab operations.
