# Operations

## Before deployment

- Confirm the VPS is yours and that its provider permits the intended HTTP service.
- Confirm public inbound TCP/80 is available. A guest firewall rule cannot override provider-side port forwarding or filtering.
- Confirm the OS is Ubuntu/Debian with systemd and apt.
- Review `setup/bootstrap.sh` and understand the firewall changes.

## Bootstrap

Run from an SSH session as a sudo-capable user:

```bash
sudo bash setup/bootstrap.sh
```

The script is designed to be re-runnable. It installs Apache, deploys the repository's static marker page, enables the default site, and allows SSH/HTTP through UFW if UFW is installed.

## Verify

From another machine:

```bash
curl -i http://SERVER_PUBLIC_IP/
curl -i --resolve controlled.example:80:SERVER_PUBLIC_IP -H 'Host: controlled.example' http://controlled.example/
```

Replace the example hostname and IP with values you control. Do not test against Nintendo production hostnames.

## Rollback

Run the repository rollback script from the checkout:

```bash
sudo bash setup/rollback.sh
```

It disables the Wii DNSploit virtual host, restores its most recent saved configuration if one exists, re-enables Apache's packaged `000-default.conf` when available, validates Apache configuration, and reloads Apache. It stops before reload if the configuration test fails.

Rollback does **not** uninstall Apache, delete the marker page, remove UFW rules, or change provider firewall settings. Review UFW rules separately if you want to remove allowances; do not disable the firewall blindly.

## Secrets

Do not paste provider API tokens into issues, commits, workflow YAML, or chat logs. Use the provider's own secret manager or GitHub Actions encrypted secrets when a future adapter is implemented.
