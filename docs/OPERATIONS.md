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

The bootstrap script backs up an existing Apache default-site file before replacing it. To restore manually, inspect `/var/backups/wii-dnsploit-vps/`, restore the desired backup, then run:

```bash
sudo apache2ctl configtest
sudo systemctl reload apache2
```

If UFW was enabled by the operator, review its rules before removing anything. The script does not disable UFW or close existing ports.

## Secrets

Do not paste provider API tokens into issues, commits, workflow YAML, or chat logs. Use the provider's own secret manager or GitHub Actions encrypted secrets when a future adapter is implemented.
