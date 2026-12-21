#!/usr/bin/env bash
set -Eeuo pipefail

log() { printf '[wii-dnsploit-vps-rollback] %s\n' "$*"; }
fail() { printf '[wii-dnsploit-vps-rollback] ERROR: %s\n' "$*" >&2; exit 1; }

[[ "${EUID}" -eq 0 ]] || fail "Run with sudo: sudo bash setup/rollback.sh"
command -v apache2ctl >/dev/null 2>&1 || fail "Apache does not appear to be installed."
command -v a2dissite >/dev/null 2>&1 || fail "a2dissite is unavailable."
command -v a2ensite >/dev/null 2>&1 || fail "a2ensite is unavailable."
command -v systemctl >/dev/null 2>&1 || fail "systemd is required."

SITE_NAME="000-wii-dnsploit-default.conf"
SITE_AVAILABLE="/etc/apache2/sites-available/${SITE_NAME}"
DEFAULT_SITE="/etc/apache2/sites-available/000-default.conf"
BACKUP_DIR="/var/backups/wii-dnsploit-vps"

log "Disabling the Wii DNSploit default virtual host."
a2dissite "${SITE_NAME%.conf}" >/dev/null 2>&1 || true

# Restore the most recent pre-existing copy, if bootstrap created one.
if [[ -d "${BACKUP_DIR}" ]]; then
  latest_backup="$(find "${BACKUP_DIR}" -maxdepth 1 -type f -name "${SITE_NAME}.*.bak" -printf '%T@ %p\n' | sort -nr | head -n1 | cut -d' ' -f2-)"
else
  latest_backup=""
fi

if [[ -n "${latest_backup}" && -f "${latest_backup}" ]]; then
  log "Restoring the previous Wii DNSploit vhost configuration backup."
  install -m 0644 "${latest_backup}" "${SITE_AVAILABLE}"
  a2ensite "${SITE_NAME%.conf}" >/dev/null
else
  log "No previous Wii DNSploit vhost backup found; removing its configuration."
  rm -f "${SITE_AVAILABLE}"
fi

if [[ -f "${DEFAULT_SITE}" ]]; then
  log "Re-enabling Apache's packaged default site."
  a2ensite 000-default.conf >/dev/null
else
  log "No packaged 000-default.conf found; leaving it disabled."
fi

log "Checking Apache configuration before reload."
apache2ctl configtest
systemctl reload apache2
log "Rollback complete. Apache has been reloaded."
log "Apache packages, marker files, and UFW rules were not removed or changed."
