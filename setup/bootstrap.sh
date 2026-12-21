#!/usr/bin/env bash
set -Eeuo pipefail

log() { printf '[wii-dnsploit-vps] %s\n' "$*"; }
fail() { printf '[wii-dnsploit-vps] ERROR: %s\n' "$*" >&2; exit 1; }

[[ "${EUID}" -eq 0 ]] || fail "Run with sudo: sudo bash setup/bootstrap.sh"
command -v apt-get >/dev/null 2>&1 || fail "This bootstrap currently supports apt-based Debian/Ubuntu systems only."
command -v systemctl >/dev/null 2>&1 || fail "systemd is required."

if [[ -r /etc/os-release ]]; then
  . /etc/os-release
  case "${ID:-}" in
    ubuntu|debian) ;;
    *) fail "Unsupported distribution: ${ID:-unknown}. Ubuntu/Debian only." ;;
  esac
else
  fail "Cannot identify operating system."
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
PAGE_SOURCE="${REPO_ROOT}/webserver/index.html"
[[ -f "${PAGE_SOURCE}" ]] || fail "Missing webserver/index.html. Run this script from a complete repository checkout."

log "Updating package index and installing Apache."
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y apache2 curl ca-certificates

SITE_AVAILABLE="/etc/apache2/sites-available/000-wii-dnsploit-default.conf"
SITE_ENABLED="/etc/apache2/sites-enabled/000-wii-dnsploit-default.conf"
DOCROOT="/var/www/wii-dnsploit-vps"
BACKUP_DIR="/var/backups/wii-dnsploit-vps"
mkdir -p "${BACKUP_DIR}" "${DOCROOT}"

if [[ -f "${SITE_ENABLED}" || -f "${SITE_AVAILABLE}" ]]; then
  for file in "${SITE_ENABLED}" "${SITE_AVAILABLE}"; do
    if [[ -f "${file}" ]]; then
      cp -a "${file}" "${BACKUP_DIR}/$(basename "${file}").$(date -u +%Y%m%dT%H%M%SZ).bak"
    fi
  done
fi

install -m 0644 "${PAGE_SOURCE}" "${DOCROOT}/index.html"

cat > "${SITE_AVAILABLE}" <<'APACHE'
<VirtualHost *:80>
    ServerName default.invalid
    DocumentRoot /var/www/wii-dnsploit-vps

    <Directory /var/www/wii-dnsploit-vps>
        Options -Indexes
        AllowOverride None
        Require all granted
    </Directory>

    ErrorLog ${APACHE_LOG_DIR}/wii-dnsploit-vps-error.log
    CustomLog ${APACHE_LOG_DIR}/wii-dnsploit-vps-access.log combined
</VirtualHost>
APACHE

a2dissite 000-default.conf >/dev/null 2>&1 || true
a2ensite 000-wii-dnsploit-default.conf >/dev/null
apache2ctl configtest
systemctl enable --now apache2
systemctl reload apache2

if command -v ufw >/dev/null 2>&1; then
  log "Configuring UFW allowances without enabling or resetting the firewall."
  ufw allow OpenSSH >/dev/null || true
  ufw allow 80/tcp >/dev/null || true
  log "UFW current status:"
  ufw status || true
else
  log "UFW is not installed; no firewall rules were changed."
fi

log "Bootstrap complete. Test with: curl -i http://127.0.0.1/"
