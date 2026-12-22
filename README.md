# Wii-DNSploit-VPS

A provider-neutral toolkit for provisioning, configuring, and monitoring Linux VPS instances for the Wii DNSploit research environment.

> **Important:** This repository does not create compute capacity by itself. A VPS provider must supply an instance and API credentials. Provider automation is opt-in and must never create paid resources without explicit approval.

## Goals

- Prepare a fresh Ubuntu or Debian VPS for hosting and diagnostics.
- Run the same Apache bootstrap in a temporary GitHub Actions Ubuntu runner for repeatable port-80 validation.
- Install and configure Apache with a predictable default virtual host.
- Provide harmless HTTP marker pages and Host-header diagnostics.
- Apply a conservative firewall baseline.
- Add health checks and GitHub Actions validation.
- Add provider adapters only where documented APIs support them.

## Current status

This is the initial foundation. It can prepare an existing Debian/Ubuntu VPS. Cloud-provider provisioning adapters, remote deployment, and monitoring integrations are not implemented yet.

## Quick start: existing VPS

1. Create a fresh supported Ubuntu LTS or Debian server with your provider.
2. Connect to it using SSH as a sudo-capable user.
3. Review `setup/bootstrap.sh` before running it.
4. Run:

   ```bash
   sudo bash setup/bootstrap.sh
   ```

5. Visit the server's public IP over HTTP to see the harmless test page.

The bootstrap script installs Apache and configures a default site with `mod_rewrite` and `AllowOverride FileInfo`, ready for the project's `.htaccess`-based EULA route. Before the str2hax site is deployed, `/eula/049/en.html` is not expected to be active. The bootstrap does not alter DNS, contact Nintendo services, install exploit code, or create a VPS with a provider.

After the matching str2hax build has been published to the project's GitHub Pages download path, deploy it with:

```bash
sudo bash setup/bootstrap.sh
sudo bash setup/deploy-str2hax-site.sh
```

The deploy script verifies the public ZIP's SHA-256, checks archive entries, installs only the `.htaccess` and `haxs/` content (leaving the root marker page intact), tests the EULA HTML and payload PNG locally, and restores previous site files if verification fails. It does not change Wii DNS.

### Temporary Ubuntu lab (no VPS required)

Open **Actions → Ubuntu Port 80 Lab → Run workflow**. The workflow runs the repository bootstrap on a temporary Ubuntu runner, confirms Apache is listening on TCP/80, and checks the EULA route with `Host: cfh.wapp.wii.com`. The runner is destroyed after the job. GitHub Actions does not expose that runner's port 80 to the public internet, so this is a local integration test—not a public website or Wii-accessible server.

## Repository layout

- `setup/` — host bootstrap, Apache virtual-host template, and rollback.
- `webserver/` — harmless test page.
- `diagnostics/` — DNS resolution, TCP reachability, HTTP, and Host-header checks, including a public-endpoint test for the original Wii Host header.
- `provisioning/` — provider adapter contract and safe provisioning policy.
- `monitoring/` — local health check.
- `research/` — provider compatibility notes.
- `.github/workflows/` — static validation.

## Safety defaults

- No paid instance creation by default.
- No secrets committed to Git.
- No SSH password login changes.
- No remote execution from GitHub Actions in this initial version.
- No modification of Wii DNS settings or Nintendo production hostnames.
- Firewall opens SSH and HTTP only; HTTPS is not configured automatically.
- Review provider costs, network exposure, and firewall rules before deployment.

## Supported baseline

- Ubuntu 22.04/24.04 LTS and Debian 12/13 (systemd, apt).
- Apache HTTP Server 2.4.
- IPv4 and IPv6 where the provider and host firewall support them.

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and [docs/OPERATIONS.md](docs/OPERATIONS.md).
