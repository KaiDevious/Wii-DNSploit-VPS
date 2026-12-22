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

The script installs Apache, deploys the repository's static marker page, enables the Wii DNSploit default virtual host, and allows SSH/HTTP through UFW if UFW is installed. Before installing Apache or changing sites, it saves the original enabled/disabled state and any pre-existing file with the same custom site name. Re-runs preserve the first snapshot.

## Temporary GitHub Actions lab

Use **Actions → Ubuntu Port 80 Lab → Run workflow** to run `setup/bootstrap.sh` on a disposable Ubuntu runner. It validates Apache on local TCP/80, the root marker page, `/eula/049/en.html`, the synthetic `Host: cfh.wapp.wii.com` request, and the project health check. The runner is temporary and inbound TCP/80 is not exposed publicly. This proves the Ubuntu/Apache configuration works, not public reachability.

## Verify

From another machine, first test whether the public TCP port is reachable:

```bash
python3 diagnostics/tcp-check.py SERVER_PUBLIC_IP 80
```

Then verify the HTTP page and controlled Host-header routing:

```bash
curl -i http://SERVER_PUBLIC_IP/
curl -i --resolve controlled.example:80:SERVER_PUBLIC_IP -H 'Host: controlled.example' http://controlled.example/
```

The TCP check performs hostname resolution (if applicable) and attempts a real TCP connection. Run it from a machine outside the VPS network to test provider-side inbound reachability. A successful guest-local check does not prove that the public provider firewall or port mapping permits inbound traffic.

For the Wii Host-header compatibility check, run the dedicated diagnostic against only your own server IP:

```bash
bash diagnostics/original-host-check.sh SERVER_PUBLIC_IPV4
```

This pins `cfh.wapp.wii.com` to the supplied IP with curl's `--resolve`; it does not alter DNS. It checks the exact `/eula/049/en.html` path, HTTP 200, `text/html`, and the harmless marker. Do not run it against an address you do not control, and do not change the Wii's DNS based on this check alone.

Replace the example hostname and IP with values you control. Do not test against Nintendo production IPs or services.

## Rollback

Run the repository rollback script from the checkout:

```bash
sudo bash setup/rollback.sh
```

Rollback requires the original state snapshot created by bootstrap. It restores the prior enabled/disabled state of Apache's packaged `000-default.conf` and any pre-existing Wii DNSploit-named virtual host. It validates Apache configuration before reload and preserves the snapshot if validation fails.

Rollback does **not** uninstall Apache, delete the marker page, remove UFW rules, or change provider firewall settings. Review UFW rules separately if you want to remove allowances; do not disable the firewall blindly.

## Secrets

Do not paste provider API tokens into issues, commits, workflow YAML, or chat logs. Use the provider's own secret manager or GitHub Actions encrypted secrets when a future adapter is implemented.


## Deploy the built str2hax site

The Wii DNSploit build workflow publishes the CI-built archive and checksum at `https://kaidevious.github.io/Wii-DNSploit/downloads/`. On the VPS, first update Apache configuration so `mod_rewrite` is enabled and the default vhost allows `FileInfo` overrides, then deploy:

```bash
cd Wii-DNSploit-VPS
git pull --ff-only
sudo bash setup/bootstrap.sh
sudo bash setup/deploy-str2hax-site.sh
```

The deployment script checks the downloaded archive against its published SHA-256 checksum, verifies required files, installs the root and `haxs/` rewrite rules, and tests `/eula/049/en.html` plus `haxs/payload.png` locally using `Host: cfh.wapp.wii.com`. Existing `.htaccess` and `haxs/` content are backed up under `/var/backups/wii-dnsploit-vps/`; if local verification fails, the previous files are restored. The root `index.html` marker remains untouched.

This is a server-side package and routing check only. It does not prove Wii browser compatibility or exploit execution. Keep Wii DNS unchanged until a separate controlled hardware-test plan is reviewed and explicitly approved.
