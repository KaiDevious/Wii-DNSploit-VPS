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

SITE_NAME="000-wii-dnsploit-default.conf"
SITE_AVAILABLE="/etc/apache2/sites-available/${SITE_NAME}"
SITE_ENABLED="/etc/apache2/sites-enabled/${SITE_NAME}"
DEFAULT_ENABLED="/etc/apache2/sites-enabled/000-default.conf"
DOCROOT="/var/www/wii-dnsploit-vps"
BACKUP_DIR="/var/backups/wii-dnsploit-vps"
STATE_FILE="${BACKUP_DIR}/original-state"
mkdir -p "${BACKUP_DIR}" "${DOCROOT}"

# Capture the pre-install state once. Re-runs must not overwrite this baseline.
if [[ ! -f "${STATE_FILE}" ]]; then
  if [[ -e "${DEFAULT_ENABLED}" ]]; then default_enabled=yes; else default_enabled=no; fi
  if [[ -f "${SITE_AVAILABLE}" ]]; then custom_available=yes; else custom_available=no; fi
  if [[ -e "${SITE_ENABLED}" ]]; then custom_enabled=yes; else custom_enabled=no; fi
  {
    printf 'default_enabled=%s\n' "${default_enabled}"
    printf 'custom_available=%s\n' "${custom_available}"
    printf 'custom_enabled=%s\n' "${custom_enabled}"
  } > "${STATE_FILE}"
  chmod 0600 "${STATE_FILE}"
  if [[ "${custom_available}" == yes ]]; then
    cp -a "${SITE_AVAILABLE}" "${BACKUP_DIR}/original-${SITE_NAME}"
  fi
  log "Saved original Apache site enablement state."
else
  log "Keeping the original Apache state snapshot from the first bootstrap."
fi

# Install Apache only after recording whether it existed before this setup.
log "Updating package index and installing Apache."
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y apache2 curl ca-certificates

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
